<?php
require_once '../includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
if (!$id) { header('Location: ../customers.php'); exit; }

try {
  
    $stmt = $pdo->prepare("DELETE FROM customer WHERE customer_id = ?");
    $stmt->execute([$id]);
    header('Location: ../customers.php?msg=Customer+deleted');
} catch (PDOException $e) {
    header('Location: ../customers.php?err=' .
        urlencode('Cannot delete: customer still has purchase records.'));
}
exit;