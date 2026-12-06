<?php
require_once '../includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
if (!$id) { header('Location: ../orders_list.php'); exit; }

try {
    // Transaction 3 Call
    $stmt = $pdo->prepare("CALL txn_delete_order(?)");
    $stmt->execute([$id]);
    header('Location: ../orders_list.php?msg=Order+deleted+and+stock+refunded');
} catch (Exception $e) {
    header('Location: ../orders_list.php?err=' . urlencode($e->getMessage()));
}
exit;