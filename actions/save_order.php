<?php
require_once '../includes/auth.php';
require_login();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: ../orders.php'); exit; }

$customerId = (int)($_POST['customer_id'] ?? 0);
$staffId    = (int)($_POST['staff_id'] ?? 0);
$date       = $_POST['purchase_date'] ?? date('Y-m-d');
$items      = json_decode($_POST['items_json'] ?? '[]', true);

if (!$customerId || !$staffId || empty($items)) {
    header('Location: ../orders.php?err=Missing+data'); exit;
}

try {
    $pdo->beginTransaction();

    // Compute total
    $total = 0;
    foreach ($items as $it) $total += $it['price'] * $it['qty'];

    // Insert purchase
    $pdo->prepare(
        "INSERT INTO purchase (customer_id, staff_id, purchase_date, total_amount)
         VALUES (?, ?, ?, ?)"
    )->execute([$customerId, $staffId, $date, $total]);
    $purchaseId = $pdo->lastInsertId();

    // Insert purchase_detail + decrement inventory
    $insDetail = $pdo->prepare(
        "INSERT INTO purchase_detail (purchase_id, product_id, quantity, subtotal)
         VALUES (?, ?, ?, ?)"
    );
    $decStock = $pdo->prepare(
        "UPDATE inventory SET quantity_on_hand = quantity_on_hand - ?
         WHERE product_id = ? AND quantity_on_hand >= ?"
    );

    foreach ($items as $it) {
        $sub = $it['price'] * $it['qty'];
        $insDetail->execute([$purchaseId, $it['product_id'], $it['qty'], $sub]);

        $decStock->execute([$it['qty'], $it['product_id'], $it['qty']]);
        if ($decStock->rowCount() === 0) {
            throw new Exception('Not enough stock for product ID ' . $it['product_id']);
        }
    }

    $pdo->commit();
    header('Location: ../orders_list.php?msg=Order+#' . $purchaseId . '+saved');
} catch (Exception $e) {
    $pdo->rollBack();
    header('Location: ../orders.php?err=' . urlencode($e->getMessage()));
}
exit;