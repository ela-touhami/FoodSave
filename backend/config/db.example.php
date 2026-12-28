<?php
// ============================================================
// FoodSave — Database configuration example
// ============================================================
// Copy this file to config/db.php and fill in your own values.
// config/db.php is excluded from version control (.gitignore).
// ============================================================

$host     = "localhost";
$port     = "3306";
$dbname   = "foodsave_db";
$username = "your_mysql_username";   // e.g. root (WAMP default)
$password = "your_mysql_password";   // empty string "" for WAMP default

try {
    $conn = new PDO(
        "mysql:host=$host;port=$port;dbname=$dbname;charset=utf8mb4",
        $username,
        $password,
        [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false
        ]
    );
} catch (PDOException $e) {
    http_response_code(500);
    header("Content-Type: application/json; charset=utf-8");
    echo json_encode([
        "success" => false,
        "message" => "Database connection failed. Check your config/db.php settings."
    ]);
    exit;
}
