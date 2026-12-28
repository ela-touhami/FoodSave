<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$data = requestData();
$userId = (int)($data["user_id"] ?? $data["client_id"] ?? $data["merchant_id"] ?? 0);

$user = requireUserRole($conn, $userId, ["client", "commercant", "admin"]);

if ($user["role"] === "client") {
    $stmt = $conn->prepare(
        "SELECT r.id, r.id AS reservation_id, r.date_reservation, r.montant_total, r.statut,
                u.nom AS client, u.telephone AS telephone_client,
                p.id AS product_id, p.nom AS produit, rd.quantite, rd.prix_unitaire
         FROM reservations r
         JOIN users u ON u.id = r.client_id
         JOIN reservation_details rd ON rd.reservation_id = r.id
         JOIN products p ON p.id = rd.product_id
         WHERE r.client_id = ?
         ORDER BY r.date_reservation DESC, r.id DESC"
    );
    $stmt->execute([$userId]);
} else if ($user["role"] === "commercant") {
    $stmt = $conn->prepare(
        "SELECT r.id, r.id AS reservation_id, r.date_reservation, r.montant_total, r.statut,
                u.nom AS client, u.telephone AS telephone_client,
                p.id AS product_id, p.nom AS produit, rd.quantite, rd.prix_unitaire
         FROM reservations r
         JOIN users u ON u.id = r.client_id
         JOIN reservation_details rd ON rd.reservation_id = r.id
         JOIN products p ON p.id = rd.product_id
         WHERE p.merchant_id = ?
         ORDER BY r.date_reservation DESC, r.id DESC"
    );
    $stmt->execute([$userId]);
} else {
    // Admin : toutes les réservations
    $stmt = $conn->prepare(
        "SELECT r.id, r.id AS reservation_id, r.date_reservation, r.montant_total, r.statut,
                u.nom AS client, u.telephone AS telephone_client,
                p.id AS product_id, p.nom AS produit, rd.quantite, rd.prix_unitaire
         FROM reservations r
         JOIN users u ON u.id = r.client_id
         JOIN reservation_details rd ON rd.reservation_id = r.id
         JOIN products p ON p.id = rd.product_id
         ORDER BY r.date_reservation DESC, r.id DESC"
    );
    $stmt->execute();
}

$rows = $stmt->fetchAll();
jsonResponse(true, "Reservations.", $rows);
