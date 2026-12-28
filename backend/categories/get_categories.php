<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

$stmt = $conn->query("SELECT id, nom, description FROM categories ORDER BY nom");
jsonResponse(true, "Liste des categories.", $stmt->fetchAll());
