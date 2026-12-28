<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$data = requestData();
$adminId = (int)($data["admin_id"] ?? $data["user_id"] ?? 0);

if ($adminId > 0) {
    requireUserRole($conn, $adminId, ["admin"]);
}

$stmt = $conn->query(
    "SELECT p.*, u.nom AS commercant, c.nom AS categorie
     FROM products p
     JOIN users u ON u.id = p.merchant_id
     JOIN categories c ON c.id = p.category_id
     ORDER BY p.created_at DESC"
);
jsonResponse(true, "Tous les produits.", $stmt->fetchAll());
