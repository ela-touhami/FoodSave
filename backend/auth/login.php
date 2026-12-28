<?php

// =============================================
// 1. CONFIGURATION ET REPONSE JSON
// =============================================

header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Accept, Authorization");

ini_set('display_errors', '0');
error_reporting(E_ALL);

function sendResponse($status, $success, $message, $data = null)
{
    http_response_code($status);
    echo json_encode([
        "success" => (bool)$success,
        "message" => (string)$message,
        "data" => $data
    ], JSON_UNESCAPED_UNICODE);
    exit;
}

// Gérer la requête OPTIONS
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Accepter uniquement POST
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(405, false, "Méthode non autorisée.");
}

// =============================================
// 2. CONNEXION A MYSQL
// =============================================

$host = "127.0.0.1";
$port = 3306;
$dbname = "foodsave_db";
$username = "root";
$passwordDB = "";

try {
    $conn = new PDO(
        "mysql:host=$host;port=$port;dbname=$dbname;charset=utf8mb4",
        $username,
        $passwordDB,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false
        ]
    );
} catch (PDOException $e) {
    error_log("Erreur connexion MySQL : " . $e->getMessage());
    sendResponse(500, false, "Impossible de se connecter à la base de données.");
}

// =============================================
// 3. RECUPERATION DES DONNEES ENVOYEES
// =============================================

$raw = file_get_contents("php://input");
$input = json_decode($raw, true);

if (!is_array($input)) {
    $input = $_POST;
}

$email = strtolower(trim($input['email'] ?? ''));
$userPassword = $input['password'] ?? '';

if (!is_string($userPassword)) {
    sendResponse(400, false, "Mot de passe invalide.");
}

if ($email === '' || $userPassword === '') {
    sendResponse(400, false, "Veuillez remplir tous les champs.");
}

// =============================================
// 4. RECHERCHER L'UTILISATEUR
// =============================================

try {
    $sql = "
        SELECT
            id,
            nom,
            email,
            password,
            telephone,
            role
        FROM users
        WHERE LOWER(email) = :email
        LIMIT 1
    ";

    $stmt = $conn->prepare($sql);
    $stmt->execute([':email' => $email]);
    $user = $stmt->fetch();

    if (!$user) {
        sendResponse(401, false, "Email ou mot de passe incorrect.");
    }

    // =========================================
    // 5. VERIFICATION DU MOT DE PASSE
    // =========================================

    $storedPassword = $user['password'];
    $passwordInfo = password_get_info($storedPassword);
    $isHashed = !empty($passwordInfo['algo']);

    if ($isHashed) {
        if (!password_verify($userPassword, $storedPassword)) {
            sendResponse(401, false, "Email ou mot de passe incorrect.");
        }

        if (password_needs_rehash($storedPassword, PASSWORD_DEFAULT)) {
            $newHash = password_hash($userPassword, PASSWORD_DEFAULT);
            $update = $conn->prepare("UPDATE users SET password = :password WHERE id = :id");
            $update->execute([':password' => $newHash, ':id' => $user['id']]);
        }
    } else {
        if (!hash_equals($storedPassword, $userPassword)) {
            sendResponse(401, false, "Email ou mot de passe incorrect.");
        }

        $newHash = password_hash($userPassword, PASSWORD_DEFAULT);
        $update = $conn->prepare("UPDATE users SET password = :password WHERE id = :id");
        $update->execute([':password' => $newHash, ':id' => $user['id']]);
    }

    // =========================================
    // 6. VERIFICATION DU ROLE
    // =========================================

    $role = strtolower(trim($user['role'] ?? ''));
    $rolesAutorises = ['client', 'commercant', 'admin'];

    if (!in_array($role, $rolesAutorises, true)) {
        sendResponse(403, false, "Rôle utilisateur non autorisé.");
    }

    // =========================================
    // 7. DONNEES UTILISATEUR
    // =========================================

    $userData = [
        "id" => (int)$user['id'],
        "user_id" => (int)$user['id'],
        "nom" => $user['nom'],
        "email" => $user['email'],
        "telephone" => $user['telephone'],
        "role" => $role
    ];

    sendResponse(200, true, "Connexion réussie.", $userData);

} catch (PDOException $e) {
    error_log("Erreur SQL login : " . $e->getMessage());
    sendResponse(500, false, "Erreur lors de la connexion.");
}
