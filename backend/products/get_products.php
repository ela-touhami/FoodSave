<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$data = requestData();
$search = trim($data["search"] ?? "");
$categoryId = (int)($data["category_id"] ?? 0);
$merchantId = (int)($data["merchant_id"] ?? 0);

$sql = "SELECT p.id, p.nom, p.description, p.prix_original, p.prix_reduit,
               p.quantite, p.date_expiration, p.image, p.category_id,
               p.merchant_id, u.nom AS commercant, c.nom AS categorie
        FROM products p
        JOIN users u ON u.id = p.merchant_id
        JOIN categories c ON c.id = p.category_id";

$conditions = [];
$params = [];

if ($merchantId > 0) {
    $conditions[] = "p.merchant_id = ?";
    $params[] = $merchantId;
} else {
    $conditions[] = "p.quantite > 0";
}

if ($search !== "") {
    $conditions[] = "(p.nom LIKE ? OR p.description LIKE ?)";
    $params[] = "%$search%";
    $params[] = "%$search%";
}

if ($categoryId > 0) {
    $conditions[] = "p.category_id = ?";
    $params[] = $categoryId;
}

if (!empty($conditions)) {
    $sql .= " WHERE " . implode(" AND ", $conditions);
}

$sql .= " ORDER BY p.created_at DESC";

$stmt = $conn->prepare($sql);
$stmt->execute($params);

jsonResponse(true, "Produits disponibles.", $stmt->fetchAll());
