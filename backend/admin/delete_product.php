<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$adminId = (int)($data["admin_id"] ?? $data["user_id"] ?? 0);
if ($adminId > 0) {
    requireUserRole($conn, $adminId, ["admin"]);
}

$id = (int)($data["product_id"] ?? $data["id"] ?? 0);
if ($id <= 0) {
    jsonResponse(false, "Identifiant du produit manquant.", null, 422);
}

$stmtImg = $conn->prepare("SELECT image FROM products WHERE id=?");
$stmtImg->execute([$id]);
$product = $stmtImg->fetch();

try {
    $stmt = $conn->prepare("DELETE FROM products WHERE id=?");
    $stmt->execute([$id]);
    if ($stmt->rowCount() === 0) {
        jsonResponse(false, "Produit introuvable.", null, 404);
    }
    if (!empty($product["image"])) {
        $path = __DIR__ . "/../uploads/" . basename($product["image"]);
        if (is_file($path)) @unlink($path);
    }
    jsonResponse(true, "Produit supprime par l'administrateur.");
} catch (PDOException $e) {
    jsonResponse(false, "Ce produit est lie a une reservation existante : suppression impossible.", null, 409);
}
