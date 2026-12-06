<?php
// includes/auth.php
require_once __DIR__ . '/../config/db.php';

function require_login() {
    if (!isset($_SESSION['staff_id'])) {
        header('Location: index.php');
        exit;
    }
}

function current_user() {
    global $pdo;
    $stmt = $pdo->prepare("SELECT * FROM staff WHERE staff_id = ?");
    $stmt->execute([$_SESSION['staff_id']]);
    return $stmt->fetch();
}