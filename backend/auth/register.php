<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();

$nom = trim($data["nom"] ?? "");
$email = strtolower(trim($data["email"] ?? ""));
$password = $data["password"] ?? "";
$telephone = trim($data["telephone"] ?? "");
$role = strtolower(trim($data["role"] ?? "client"));

if ($nom === "" || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 6) {
    jsonResponse(false, "Nom, email valide et mot de passe de 6 caracteres minimum sont obligatoires.", null, 422);
}

if (!in_array($role, ["client", "commercant"], true)) {
    jsonResponse(false, "Role invalide. L'inscription publique accepte client ou commercant.", null, 422);
}

try {
    $stmt = $conn->prepare("INSERT INTO users (nom, email, password, telephone, role) VALUES (?, ?, ?, ?, ?)");
    $stmt->execute([$nom, $email, password_hash($password, PASSWORD_DEFAULT), $telephone, $role]);
    $newId = (int)$conn->lastInsertId();
    jsonResponse(true, "Inscription reussie.", [
        "id" => $newId,
        "user_id" => $newId,
        "nom" => $nom,
        "email" => $email,
        "role" => $role
    ]);
} catch (PDOException $e) {
    if ($e->getCode() === "23000") {
        jsonResponse(false, "Cette adresse email est deja utilisee.", null, 409);
    }
    jsonResponse(false, "Erreur lors de l'inscription.", null, 500);
}
