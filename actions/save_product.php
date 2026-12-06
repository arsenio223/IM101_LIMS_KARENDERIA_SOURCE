<?php
require_once '../includes/auth.php';
require_login();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: ../products.php'); exit; }

$name   = trim($_POST['product_name'] ?? '');
$sell   = (float)($_POST['selling_price'] ?? 0);
$cost   = (float)($_POST['cost_price'] ?? 0);
$stock  = (int)($_POST['quantity_on_hand'] ?? 0);
$id     = $_POST['product_id'] ?? null;

if ($name === '' || $sell <= 0 || $cost <= 0) {
    header('Location: ../products.php?err=Please+fill+all+fields'); exit;
}

try {
    $pdo->beginTransaction();

    if ($id) {
        // UPDATE
        $pdo->prepare("UPDATE product SET product_name=?, selling_price=?, cost_price=? WHERE product_id=?")
            ->execute([$name, $sell, $cost, $id]);

        // Upsert inventory
        $exists = $pdo->prepare("SELECT inventory_id FROM inventory WHERE product_id=?");
        $exists->execute([$id]);
        if ($exists->fetch()) {
            $pdo->prepare("UPDATE inventory SET quantity_on_hand=? WHERE product_id=?")
                ->execute([$stock, $id]);
        } else {
            $pdo->prepare("INSERT INTO inventory (product_id, quantity_on_hand) VALUES (?, ?)")
                ->execute([$id, $stock]);
        }
    } else {
        // INSERT
        $pdo->prepare("INSERT INTO product (product_name, selling_price, cost_price) VALUES (?, ?, ?)")
            ->execute([$name, $sell, $cost]);
        $newId = $pdo->lastInsertId();

        $pdo->prepare("INSERT INTO inventory (product_id, quantity_on_hand) VALUES (?, ?)")
            ->execute([$newId, $stock]);
    }

    $pdo->commit();
    header('Location: ../products.php?msg=Product+saved');
} catch (Exception $e) {
    $pdo->rollBack();
    header('Location: ../products.php?err=' . urlencode($e->getMessage()));
}
exit;