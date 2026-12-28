<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$clientId = (int)($data["client_id"] ?? $data["user_id"] ?? 0);
requireUserRole($conn, $clientId, ["client"]);

$items = $data["items"] ?? [];

// Si l'application envoie un seul produit directement (ex: depuis ProductDetail)
if ((!is_array($items) || count($items) === 0) && !empty($data["product_id"])) {
    $items = [[
        "product_id" => (int)$data["product_id"],
        "quantite" => (int)($data["quantite"] ?? 1)
    ]];
}

if (!is_array($items) || count($items) === 0) {
    jsonResponse(false, "La reservation doit contenir au moins un produit.", null, 422);
}

try {
    $conn->beginTransaction();
    $merchantId = null;
    $total = 0;
    $validated = [];

    foreach ($items as $item) {
        $productId = (int)($item["product_id"] ?? 0);
        $qty = (int)($item["quantite"] ?? 0);
        if ($productId <= 0 || $qty <= 0) {
            throw new Exception("Produit ou quantite invalide.");
        }

        $stmt = $conn->prepare("SELECT id, merchant_id, nom, prix_reduit, quantite FROM products WHERE id=? FOR UPDATE");
        $stmt->execute([$productId]);
        $product = $stmt->fetch();
        if (!$product || (int)$product["quantite"] < $qty) {
            throw new Exception("Produit '{$product['nom']}' indisponible ou quantite en stock insuffisante.");
        }

        if ($merchantId === null) {
            $merchantId = (int)$product["merchant_id"];
        }
        if ($merchantId !== (int)$product["merchant_id"]) {
            throw new Exception("Une reservation doit contenir des produits d'un seul commercant.");
        }

        $price = (float)$product["prix_reduit"];
        $total += $price * $qty;
        $validated[] = ["product_id" => $productId, "quantite" => $qty, "prix" => $price];
    }

    $stmt = $conn->prepare("INSERT INTO reservations (client_id, montant_total, statut) VALUES (?, ?, 'en_attente')");
    $stmt->execute([$clientId, $total]);
    $reservationId = (int)$conn->lastInsertId();

    $detailStmt = $conn->prepare("INSERT INTO reservation_details (reservation_id, product_id, quantite, prix_unitaire) VALUES (?, ?, ?, ?)");
    $stockStmt = $conn->prepare("UPDATE products SET quantite = quantite - ? WHERE id = ?");

    foreach ($validated as $item) {
        $detailStmt->execute([$reservationId, $item["product_id"], $item["quantite"], $item["prix"]]);
        $stockStmt->execute([$item["quantite"], $item["product_id"]]);
    }

    $conn->commit();
    jsonResponse(true, "Reservation enregistree avec succes.", [
        "id" => $reservationId,
        "reservation_id" => $reservationId,
        "montant_total" => number_format($total, 2, ".", "")
    ]);
} catch (Throwable $e) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    jsonResponse(false, $e->getMessage(), null, 422);
}
