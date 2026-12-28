<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$clientId = (int)($data["client_id"] ?? $data["user_id"] ?? 0);
$reservationId = (int)($data["reservation_id"] ?? $data["id"] ?? 0);

requireUserRole($conn, $clientId, ["client", "admin"]);

try {
    $conn->beginTransaction();
    $stmt = $conn->prepare("SELECT id, statut FROM reservations WHERE id=? AND client_id=? FOR UPDATE");
    $stmt->execute([$reservationId, $clientId]);
    $reservation = $stmt->fetch();

    if (!$reservation || $reservation["statut"] !== "en_attente") {
        throw new Exception("Reservation introuvable ou deja traitee.");
    }

    $restore = $conn->prepare(
        "UPDATE products p
         JOIN reservation_details rd ON rd.product_id=p.id
         SET p.quantite = p.quantite + rd.quantite
         WHERE rd.reservation_id = ?"
    );
    $restore->execute([$reservationId]);

    $update = $conn->prepare("UPDATE reservations SET statut='annulee' WHERE id=?");
    $update->execute([$reservationId]);

    $conn->commit();
    jsonResponse(true, "Reservation annulee avec succes.");
} catch (Throwable $e) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    jsonResponse(false, $e->getMessage(), null, 422);
}
