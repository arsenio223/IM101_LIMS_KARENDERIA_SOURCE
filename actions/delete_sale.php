<?php
require_once '../includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
if (!$id) { header('Location: ../dashboard.php'); exit; }

// This single DELETE fires trg_sales_before_delete → archives row.
// Line items cascade-delete via FK ON DELETE CASCADE.
$stmt = $pdo->prepare("DELETE FROM sales WHERE sales_id=? AND staff_id=?");
$stmt->execute([$id, $_SESSION['staff_id']]);

header('Location: ../dashboard.php');
exit;