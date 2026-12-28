<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

// Supporte a la fois multipart/form-data et JSON
$data = requestData();

$merchantId = (int)($data["merchant_id"] ?? 0);
$nom = trim($data["nom"] ?? "");
$description = trim($data["description"] ?? "");
$prixOriginal = (float)($data["prix_original"] ?? 0);
$prixReduit = (float)($data["prix_reduit"] ?? 0);
$quantite = (int)($data["quantite"] ?? 0);
$dateExpiration = trim($data["date_expiration"] ?? "");
$categoryId = (int)($data["category_id"] ?? 0);

// Verifier le role commercant
requireUserRole($conn, $merchantId, ["commercant"]);

// Validation des champs
if (
    $nom === "" ||
    $prixOriginal <= 0 ||
    $prixReduit <= 0 ||
    $prixReduit > $prixOriginal ||
    $quantite <= 0 ||
    $categoryId <= 0
) {
    jsonResponse(false, "Verifiez le nom, les prix (prix reduit <= prix original), la quantite (> 0) et la categorie.", null, 422);
}

// Verifier l'existence de la categorie
$checkCat = $conn->prepare("SELECT id FROM categories WHERE id = ?");
$checkCat->execute([$categoryId]);
if (!$checkCat->fetch()) {
    jsonResponse(false, "Categorie selectionnee inexistante.", null, 422);
}

// Traitement de l'image (si envoyee)
$imageName = null;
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
        $destPath = $uploadDir . $newFileName;
        if (move_uploaded_file($fileTmp, $destPath)) {
            $imageName = $newFileName;
        }
    }
}

// Insertion en base de donnees
$stmt = $conn->prepare(
    "INSERT INTO products
    (nom, description, prix_original, prix_reduit, quantite,
     date_expiration, image, category_id, merchant_id)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
);

$stmt->execute([
    $nom,
    $description,
    $prixOriginal,
    $prixReduit,
    $quantite,
    ($dateExpiration !== "" ? $dateExpiration : null),
    $imageName,
    $categoryId,
    $merchantId
]);

$newId = (int)$conn->lastInsertId();

jsonResponse(true, "Produit ajoute avec succes.", [
    "id" => $newId,
    "nom" => $nom,
    "image" => $imageName
]);
