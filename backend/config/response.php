<?php
header("Content-Type: application/json; charset=utf-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization, Accept");

if (($_SERVER["REQUEST_METHOD"] ?? "") === "OPTIONS") {
    http_response_code(204);
    exit;
}

function jsonResponse($success, $message, $data = null, $status = 200) {
    http_response_code($status);
    $out = ["success" => (bool)$success, "message" => (string)$message];
    if ($data !== null) $out["data"] = $data;
    echo json_encode($out, JSON_UNESCAPED_UNICODE);
    exit;
}

function requestData() {
    $raw = file_get_contents("php://input");
    $json = json_decode($raw, true);
    if (is_array($json)) {
        return array_merge($_GET, $_POST, $json);
    }
    return array_merge($_GET, $_POST);
}

function requireUserRole(PDO $conn, $userId, array $roles) {
    $userId = (int)$userId;
    if ($userId <= 0) {
        jsonResponse(false, "Identifiant utilisateur manquant ou invalide.", null, 401);
    }
    $stmt = $conn->prepare("SELECT id, nom, email, role FROM users WHERE id = ?");
    $stmt->execute([$userId]);
    $user = $stmt->fetch();
    if (!$user || !in_array($user["role"], $roles, true)) {
        jsonResponse(false, "Acces refuse : permissions insuffisantes.", null, 403);
    }
    return $user;
}
