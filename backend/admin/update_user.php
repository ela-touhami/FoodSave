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

$targetId = (int)($data["user_id"] ?? $data["id"] ?? 0);
if ($targetId <= 0) {
    jsonResponse(false, "Identifiant utilisateur requis.", null, 422);
}

$nom = trim($data["nom"] ?? "");
$email = strtolower(trim($data["email"] ?? ""));
$telephone = trim($data["telephone"] ?? "");
$role = strtolower(trim($data["role"] ?? ""));
$password = trim($data["password"] ?? "");

if ($nom === "" || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    jsonResponse(false, "Nom et email valide sont obligatoires.", null, 422);
}

if (!in_array($role, ["client", "commercant", "admin"], true)) {
    jsonResponse(false, "Role invalide. Choisissez entre client, commercant ou admin.", null, 422);
}

// Verifier l'existence du compte
$stmt = $conn->prepare("SELECT id, role FROM users WHERE id = ?");
$stmt->execute([$targetId]);
$currentUser = $stmt->fetch();

if (!$currentUser) {
    jsonResponse(false, "Utilisateur introuvable.", null, 404);
}

// Verifier si l'email est deja pris par un autre utilisateur
$stmtCheck = $conn->prepare("SELECT id FROM users WHERE LOWER(email) = ? AND id != ?");
$stmtCheck->execute([$email, $targetId]);
if ($stmtCheck->fetch()) {
    jsonResponse(false, "Cette adresse email est deja utilisee par un autre compte.", null, 409);
}

try {
    if ($password !== "") {
        if (strlen($password) < 6) {
            jsonResponse(false, "Le nouveau mot de passe doit comporter au moins 6 caracteres.", null, 422);
        }
        $sql = "UPDATE users SET nom = ?, email = ?, telephone = ?, role = ?, password = ? WHERE id = ?";
        $params = [
            $nom,
            $email,
            $telephone !== "" ? $telephone : null,
            $role,
            password_hash($password, PASSWORD_DEFAULT),
            $targetId
        ];
    } else {
        $sql = "UPDATE users SET nom = ?, email = ?, telephone = ?, role = ? WHERE id = ?";
        $params = [
            $nom,
            $email,
            $telephone !== "" ? $telephone : null,
            $role,
            $targetId
        ];
    }

    $updateStmt = $conn->prepare($sql);
    $updateStmt->execute($params);

    jsonResponse(true, "Utilisateur '{$nom}' modifie avec succes.", [
        "id" => $targetId,
        "nom" => $nom,
        "email" => $email,
        "telephone" => $telephone,
        "role" => $role
    ]);
} catch (PDOException $e) {
    jsonResponse(false, "Erreur lors de la modification de l'utilisateur : " . $e->getMessage(), null, 500);
}
