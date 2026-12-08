<?php
require_once '../includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
if (!$id) { 
    header('Location: ../products.php'); 
    exit; 
}

try {
    // The ON DELETE SET NULL constraint we added will handle the order history automatically.
    $stmt = $pdo->prepare("DELETE FROM product WHERE product_id = ?");
    $stmt->execute([$id]);
    
    // Redirect back to the products page with a success message
    header('Location: ../products.php?msg=Product+deleted+successfully');
    exit;

} catch (PDOException $e) {
    // If something else goes wrong, show an error
    header('Location: ../products.php?err=' . urlencode('Cannot delete: ' . $e->getMessage()));
    exit;
}