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

// Empecher l'administrateur de supprimer son propre compte
if ($adminId > 0 && $targetId === $adminId) {
    jsonResponse(false, "Vous ne pouvez pas supprimer votre propre compte administrateur.", null, 403);
}

$stmt = $conn->prepare("SELECT id, nom, role FROM users WHERE id = ?");
$stmt->execute([$targetId]);
$targetUser = $stmt->fetch();

if (!$targetUser) {
    jsonResponse(false, "Utilisateur introuvable.", null, 404);
}

try {
    $conn->beginTransaction();

    if ($targetUser["role"] === "commercant") {
        // Supprimer les details de reservation lies aux produits de ce commercant
        $conn->prepare(
            "DELETE rd FROM reservation_details rd
             JOIN products p ON p.id = rd.product_id
             WHERE p.merchant_id = ?"
        )->execute([$targetId]);

        // Supprimer les produits
        $conn->prepare("DELETE FROM products WHERE merchant_id = ?")->execute([$targetId]);
    } else if ($targetUser["role"] === "client") {
        // Supprimer les details de reservations du client
        $conn->prepare(
            "DELETE rd FROM reservation_details rd
             JOIN reservations r ON r.id = rd.reservation_id
             WHERE r.client_id = ?"
        )->execute([$targetId]);

        // Supprimer les reservations du client
        $conn->prepare("DELETE FROM reservations WHERE client_id = ?")->execute([$targetId]);
    }

    // Supprimer l'utilisateur
    $del = $conn->prepare("DELETE FROM users WHERE id = ?");
    $del->execute([$targetId]);

    $conn->commit();
    jsonResponse(true, "Utilisateur '{$targetUser['nom']}' supprime avec succes.");
} catch (Throwable $e) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    jsonResponse(false, "Erreur lors de la suppression de l'utilisateur : " . $e->getMessage(), null, 500);
}
