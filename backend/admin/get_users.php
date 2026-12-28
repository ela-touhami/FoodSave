<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$data = requestData();
$adminId = (int)($data["admin_id"] ?? $data["user_id"] ?? 0);

if ($adminId > 0) {
    requireUserRole($conn, $adminId, ["admin"]);
}

$stmt = $conn->query("SELECT id, nom, email, telephone, role, created_at FROM users ORDER BY created_at DESC");
jsonResponse(true, "Liste des utilisateurs.", $stmt->fetchAll());
