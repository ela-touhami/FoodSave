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

$stmt = $conn->prepare("SELECT * FROM products WHERE id = ? AND merchant_id = ?");
$stmt->execute([$id, $merchantId]);
$existing = $stmt->fetch();

if (!$existing) {
    jsonResponse(false, "Produit introuvable ou non autorise.", null, 404);
}

$nom = trim($data["nom"] ?? $existing["nom"]);
$description = trim($data["description"] ?? $existing["description"]);
$prixOriginal = isset($data["prix_original"]) ? (float)$data["prix_original"] : (float)$existing["prix_original"];
$prixReduit = isset($data["prix_reduit"]) ? (float)$data["prix_reduit"] : (float)$existing["prix_reduit"];
$quantite = isset($data["quantite"]) ? (int)$data["quantite"] : (int)$existing["quantite"];
$dateExpiration = isset($data["date_expiration"]) ? trim($data["date_expiration"]) : $existing["date_expiration"];
$categoryId = (int)($data["category_id"] ?? $existing["category_id"]);

if ($nom === "" || $prixOriginal <= 0 || $prixReduit <= 0 || $prixReduit > $prixOriginal || $quantite < 0 || $categoryId <= 0) {
    jsonResponse(false, "Donnees produit invalides. Verifiez les prix, quantites et categorie.", null, 422);
}

// Optionnel : traitement nouvelle image
$imageName = $existing["image"];
if (isset($_FILES["image"]) && $_FILES["image"]["error"] === UPLOAD_ERR_OK) {
    $fileTmp = $_FILES["image"]["tmp_name"];
    $fileName = $_FILES["image"]["name"];
    $ext = strtolower(pathinfo($fileName, PATHINFO_EXTENSION));
    $allowed = ["jpg", "jpeg", "png", "gif", "webp"];

    if (in_array($ext, $allowed, true)) {
        $uploadDir = __DIR__ . "/../uploads/";
        if (!is_dir($uploadDir)) {
            mkdir($uploadDir, 0777, true);
        }
        $newFileName = "prod_" . time() . "_" . bin2hex(random_bytes(4)) . "." . $ext;
        if (move_uploaded_file($fileTmp, $uploadDir . $newFileName)) {
            if ($existing["image"]) {
                $oldPath = $uploadDir . basename($existing["image"]);
                if (is_file($oldPath)) @unlink($oldPath);
            }
            $imageName = $newFileName;
        }
    }
}

$updateStmt = $conn->prepare(
    "UPDATE products
     SET nom = ?, description = ?, prix_original = ?, prix_reduit = ?, quantite = ?, date_expiration = ?, image = ?, category_id = ?
     WHERE id = ? AND merchant_id = ?"
);

$updateStmt->execute([
    $nom,
    $description,
    $prixOriginal,
    $prixReduit,
    $quantite,
    ($dateExpiration !== "" ? $dateExpiration : null),
    $imageName,
    $categoryId,
    $id,
    $merchantId
]);

jsonResponse(true, "Produit modifie avec succes.", [
    "id" => $id,
    "nom" => $nom,
    "image" => $imageName
]);
