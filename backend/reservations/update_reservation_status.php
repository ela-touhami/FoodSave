<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$merchantId = (int)($data["merchant_id"] ?? $data["user_id"] ?? 0);
$reservationId = (int)($data["reservation_id"] ?? $data["id"] ?? 0);
$status = strtolower(trim($data["statut"] ?? $data["status"] ?? ""));

requireUserRole($conn, $merchantId, ["commercant", "admin"]);

if (!in_array($status, ["confirmee", "refusee", "terminee"], true)) {
    jsonResponse(false, "Statut invalide. Utilisez confirmee, refusee ou terminee.", null, 422);
}

try {
    $conn->beginTransaction();
    $check = $conn->prepare(
        "SELECT r.id, r.statut FROM reservations r
         JOIN reservation_details rd ON rd.reservation_id=r.id
         JOIN products p ON p.id=rd.product_id
         WHERE r.id=? AND p.merchant_id=? FOR UPDATE"
    );
    $check->execute([$reservationId, $merchantId]);
    $reservation = $check->fetch();

    if (!$reservation) {
        throw new Exception("Reservation introuvable ou non autorisee.");
    }

    if ($reservation["statut"] !== "en_attente" && !($reservation["statut"] === "confirmee" && $status === "terminee")) {
        throw new Exception("Transition de statut non autorisee pour cette reservation.");
    }

    if ($status === "refusee") {
        $restore = $conn->prepare(
            "UPDATE products p
             JOIN reservation_details rd ON rd.product_id=p.id
             SET p.quantite=p.quantite+rd.quantite
             WHERE rd.reservation_id=? AND p.merchant_id=?"
        );
        $restore->execute([$reservationId, $merchantId]);
    }

    $update = $conn->prepare("UPDATE reservations SET statut=? WHERE id=?");
    $update->execute([$status, $reservationId]);

    $conn->commit();
    jsonResponse(true, "Statut de reservation mis a jour avec succes.", [
        "reservation_id" => $reservationId,
        "statut" => $status
    ]);
} catch (Throwable $e) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    jsonResponse(false, $e->getMessage(), null, 422);
}
