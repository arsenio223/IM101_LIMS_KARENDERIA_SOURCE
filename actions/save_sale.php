<?php
require_once '../includes/auth.php';
require_login();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { 
    header('Location: ../calculator.php'); 
    exit; 
}

$staffId = $_SESSION['staff_id'];
$date    = $_POST['sales_date'];
$items   = json_decode($_POST['items_json'] ?? '[]', true);
$editId  = $_POST['edit_id'] ?: null;

if (empty($items)) { die('No dishes to save.'); }

$totalSales = 0; $totalCapital = 0;
foreach ($items as $it) {
    $totalSales   += $it['price'] * $it['qty'];
    $totalCapital += $it['capital'];
}
$totalProfit = $totalSales - $totalCapital;

try {
    if ($editId) {
        $stmt = $pdo->prepare("UPDATE sales SET sales_date=?, total_sales=?, total_profit=? WHERE sales_id=? AND staff_id=?");
        $stmt->execute([$date, $totalSales, $totalProfit, $editId, $staffId]);
        $salesId = $editId;
        $pdo->prepare("DELETE FROM sales_line_item WHERE sales_id=?")->execute([$salesId]);
    } else {
        $stmt = $pdo->prepare("CALL txn_save_daily_entry(?, ?, ?, ?, @new_id)");
        $stmt->execute([$staffId, $date, $totalSales, $totalProfit]);
        $result = $pdo->query("SELECT @new_id AS new_id")->fetch();
        $salesId = $result['new_id'];
    }

    $ins = $pdo->prepare(
        "INSERT INTO sales_line_item (sales_id, dish_name, capital_per_dish, price_per_order, quantity_sold, line_capital, line_sales)
         VALUES (?, ?, ?, ?, ?, ?, ?)"
    );
    foreach ($items as $it) {
        $ins->execute([
            $salesId, 
            $it['name'], 
            $it['capital'] / max(1, $it['qty']),
            $it['price'], 
            $it['qty'], 
            $it['capital'], 
            $it['price'] * $it['qty'],
        ]);
    }

    // --- LOCK THE EXACT ORDER IDS ---
    if (!empty($_POST['synced_order_ids'])) {
        if (!isset($_SESSION['calculated_order_ids'])) {
            $_SESSION['calculated_order_ids'] = [];
        }
        $syncedIds = json_decode($_POST['synced_order_ids'], true);
        foreach ($syncedIds as $id) {
            $_SESSION['calculated_order_ids'][] = (int)$id;
        }
    }

    header('Location: ../dashboard.php');
    exit;

} catch (Exception $e) {
    die('Save failed: ' . $e->getMessage());
}