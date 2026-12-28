<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$id = (int)($data["id"] ?? $data["product_id"] ?? 0);
$merchantId = (int)($data["merchant_id"] ?? 0);

requireUserRole($conn, $merchantId, ["commercant"]);

$stmt = $conn->prepare("SELECT image FROM products WHERE id = ? AND merchant_id = ?");
$stmt->execute([$id, $merchantId]);
$product = $stmt->fetch();

if (!$product) {
    jsonResponse(false, "Produit introuvable ou non autorise.", null, 404);
}

try {
    $del = $conn->prepare("DELETE FROM products WHERE id = ? AND merchant_id = ?");
    $del->execute([$id, $merchantId]);
    if (!empty($product["image"])) {
        $path = __DIR__ . "/../uploads/" . basename($product["image"]);
        if (is_file($path)) @unlink($path);
    }
    jsonResponse(true, "Produit supprime.");
} catch (PDOException $e) {
    jsonResponse(false, "Ce produit est deja lie a une reservation. Vous pouvez modifier sa quantite a zero.", null, 409);
}
