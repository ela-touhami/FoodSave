<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") jsonResponse(false, "Methode POST requise.", null, 405);
$data = requestData();
requireUserRole($conn, $data["admin_id"] ?? 0, ["admin"]);

$nom = trim($data["nom"] ?? "");
$description = trim($data["description"] ?? "");
if ($nom === "") jsonResponse(false, "Le nom de la categorie est obligatoire.", null, 422);

$stmt = $conn->prepare("INSERT INTO categories (nom, description) VALUES (?, ?)");
$stmt->execute([$nom, $description]);
jsonResponse(true, "Categorie ajoutee.", ["id" => (int)$conn->lastInsertId()]);
