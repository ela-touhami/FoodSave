<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$id = (int)($_GET["id"] ?? 0);
if ($id <= 0) jsonResponse(false, "Identifiant produit invalide.", null, 422);

$stmt = $conn->prepare(
    "SELECT p.*, u.nom AS commercant, c.nom AS categorie
     FROM products p
     JOIN users u ON u.id = p.merchant_id
     JOIN categories c ON c.id = p.category_id
     WHERE p.id = ?"
);
$stmt->execute([$id]);
$product = $stmt->fetch();
if (!$product) jsonResponse(false, "Produit introuvable.", null, 404);
jsonResponse(true, "Details du produit.", $product);
