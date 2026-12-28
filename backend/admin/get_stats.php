<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$data = requestData();
$adminId = (int)($data["admin_id"] ?? $data["user_id"] ?? 0);

if ($adminId > 0) {
    requireUserRole($conn, $adminId, ["admin"]);
}

$nbClients = (int)$conn->query("SELECT COUNT(*) FROM users WHERE role = 'client'")->fetchColumn();
$nbMerchants = (int)$conn->query("SELECT COUNT(*) FROM users WHERE role = 'commercant'")->fetchColumn();
$nbProducts = (int)$conn->query("SELECT COUNT(*) FROM products")->fetchColumn();
$nbActiveProducts = (int)$conn->query("SELECT COUNT(*) FROM products WHERE quantite > 0")->fetchColumn();
$nbReservations = (int)$conn->query("SELECT COUNT(*) FROM reservations")->fetchColumn();

$volumeSql = "SELECT COALESCE(SUM(montant_total), 0) FROM reservations WHERE statut IN ('confirmee', 'terminee')";
$volumeTotal = (float)$conn->query($volumeSql)->fetchColumn();

$pendingSql = "SELECT COUNT(*) FROM reservations WHERE statut = 'en_attente'";
$nbPendingReservations = (int)$conn->query($pendingSql)->fetchColumn();

jsonResponse(true, "Statistiques de la plateforme FoodSave.", [
    "clients" => $nbClients,
    "commercants" => $nbMerchants,
    "total_utilisateurs" => $nbClients + $nbMerchants + 1,
    "produits_total" => $nbProducts,
    "produits_actifs" => $nbActiveProducts,
    "reservations_total" => $nbReservations,
    "reservations_en_attente" => $nbPendingReservations,
    "volume_ventes_dt" => number_format($volumeTotal, 2, ".", "")
]);
