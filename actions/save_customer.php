<?php
require_once '../includes/auth.php';
require_login();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../customers.php'); exit;
}

$name    = trim($_POST['customer_name'] ?? '');
$contact = trim($_POST['contact_number'] ?? '');
$id      = $_POST['customer_id'] ?? null;

if ($name === '' || $contact === '') {
    header('Location: ../customers.php?err=Name+and+contact+are+required'); exit;
}

try {
    if ($id) {
        // UPDATE
        $stmt = $pdo->prepare(
            "UPDATE customer SET customer_name = ?, contact_number = ?
             WHERE customer_id = ?"
        );
        $stmt->execute([$name, $contact, $id]);
        header('Location: ../customers.php?msg=Customer+updated'); exit;
    } else {
        // INSERT
        $stmt = $pdo->prepare(
            "INSERT INTO customer (customer_name, contact_number) VALUES (?, ?)"
        );
        $stmt->execute([$name, $contact]);
        header('Location: ../customers.php?msg=Customer+added'); exit;
    }
} catch (PDOException $e) {
    header('Location: ../customers.php?err=' . urlencode($e->getMessage())); exit;
}