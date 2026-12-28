<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$adminId = (int)($data["admin_id"] ?? $data["current_user_id"] ?? 0);
if ($adminId > 0) {
    requireUserRole($conn, $adminId, ["admin"]);
}

$nom = trim($data["nom"] ?? "");
$email = strtolower(trim($data["email"] ?? ""));
$password = $data["password"] ?? "";
$telephone = trim($data["telephone"] ?? "");
$role = strtolower(trim($data["role"] ?? "client"));

if ($nom === "" || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 6) {
    jsonResponse(false, "Nom, email valide et mot de passe d'au moins 6 caracteres sont obligatoires.", null, 422);
}

if (!in_array($role, ["client", "commercant", "admin"], true)) {
    jsonResponse(false, "Role invalide. Choisissez entre client, commercant ou admin.", null, 422);
}

try {
    $stmt = $conn->prepare("INSERT INTO users (nom, email, password, telephone, role) VALUES (?, ?, ?, ?, ?)");
    $stmt->execute([
        $nom,
        $email,
        password_hash($password, PASSWORD_DEFAULT),
        $telephone !== "" ? $telephone : null,
        $role
    ]);

    $newId = (int)$conn->lastInsertId();
    jsonResponse(true, "Utilisateur '{$nom}' ajoute avec succes.", [
        "id" => $newId,
        "nom" => $nom,
        "email" => $email,
        "telephone" => $telephone,
        "role" => $role
    ]);
} catch (PDOException $e) {
    if ($e->getCode() === "23000") {
        jsonResponse(false, "Cette adresse email est deja utilisee par un autre compte.", null, 409);
    }
    jsonResponse(false, "Erreur lors de l'ajout de l'utilisateur : " . $e->getMessage(), null, 500);
}
