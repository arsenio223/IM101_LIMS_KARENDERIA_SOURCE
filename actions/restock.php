<?php
require_once '../includes/auth.php';
require_login();
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $stmt = $pdo->prepare("CALL sp_restock_product(?, ?)");
    $stmt->execute([$_POST['product_id'], $_POST['qty']]);
    header('Location: ../products.php?msg=Restocked');
    exit;
}