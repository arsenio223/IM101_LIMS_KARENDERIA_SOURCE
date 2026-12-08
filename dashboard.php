<?php
require_once 'includes/auth.php';
require_login();

if (($_SESSION['role'] ?? 'staff') !== 'owner') {
    header('Location: orders.php');
    exit;
}

$user = current_user();

// 1. Direct Query for Today's Sales (Bypasses the function to ensure accuracy)
$stmt = $pdo->prepare("SELECT COALESCE(SUM(total_sales), 0) FROM sales WHERE sales_date = ?");
$stmt->execute([date('Y-m-d')]);
$todayTotal = $stmt->fetchColumn();

// 2. All-time Profit
$stmt = $pdo->prepare("SELECT COALESCE(SUM(total_profit),0) FROM sales WHERE staff_id=?");
$stmt->execute([$_SESSION['staff_id']]);
$allProfit = $stmt->fetchColumn();

// 3. All-time Sales
$stmt = $pdo->prepare("SELECT COALESCE(SUM(total_sales),0) FROM sales WHERE staff_id=?");
$stmt->execute([$_SESSION['staff_id']]);
$allSales = $stmt->fetchColumn();

// 4. Top Selling Dish
$stmt = $pdo->prepare("SELECT li.dish_name, SUM(li.quantity_sold) AS qty FROM sales_line_item li JOIN sales s ON s.sales_id = li.sales_id WHERE s.staff_id = ? GROUP BY li.dish_name ORDER BY qty DESC LIMIT 1");
$stmt->execute([$_SESSION['staff_id']]);
$top = $stmt->fetch();

// 5. Recent Calculations
$stmt = $pdo->prepare("SELECT s.*, (SELECT COUNT(*) FROM sales_line_item li WHERE li.sales_id = s.sales_id) AS items FROM sales s WHERE s.staff_id = ? ORDER BY s.sales_date DESC, s.sales_id DESC LIMIT 10");
$stmt->execute([$_SESSION['staff_id']]);
$sales = $stmt->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Dashboard | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=41">
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1>Welcome back, <?= htmlspecialchars(explode(' ', $user['full_name'])[0]) ?></h1>
            <p class="muted">Today's Sales: <strong>₱<?= number_format($todayTotal, 2) ?></strong></p>
        </div>
        <a href="calculator.php" class="btn-primary">New Entry</a>
    </header>

    <div class="stat-grid">
        <div class="stat-card">
            <span class="stat-label">Total Profit</span>
            <h2>₱<?= number_format($allProfit, 2) ?></h2>
            <span class="badge badge-green">All-time</span>
        </div>
        <div class="stat-card">
            <span class="stat-label">Total Sales</span>
            <h2>₱<?= number_format($allSales, 2) ?></h2>
            <span class="badge badge-green">All-time</span>
        </div>
        <div class="stat-card">
            <span class="stat-label">Top Selling Dish</span>
            <h2><?= htmlspecialchars($top['dish_name'] ?? '—') ?></h2>
            <span class="badge badge-orange"><?= $top['qty'] ?? 0 ?> orders</span>
        </div>
    </div>

    <section class="panel">
        <div class="panel-head">
            <h3>Recent Calculations</h3>
            <a href="report.php" class="muted small">View Report</a>
        </div>

        <?php if (!$sales): ?>
            <p class="muted pad">No records yet. <a href="calculator.php">Add your first sale</a>.</p>
        <?php else: ?>
        <div class="table-wrap">
            <table>
                <thead>
                    <tr><th>Date</th><th>Total Sales</th><th>Total Capital</th><th>Net Profit</th><th>Actions</th></tr>
                </thead>
                <tbody>
                <?php foreach ($sales as $s): $capital = $s['total_sales'] - $s['total_profit']; ?>
                    <tr>
                        <td><strong><?= date('M j, Y', strtotime($s['sales_date'])) ?></strong><div class="muted small"><?= $s['items'] ?> dish<?= $s['items']!=1?'es':'' ?></div></td>
                        <td>₱<?= number_format($s['total_sales'],2) ?></td>
                        <td>₱<?= number_format($capital,2) ?></td>
                        <td><span class="profit">+₱<?= number_format($s['total_profit'],2) ?></span></td>
                        <td class="actions">
                            <a href="details.php?id=<?= $s['sales_id'] ?>" class="btn-sm btn-view">View</a>
                            <a href="calculator.php?edit=<?= $s['sales_id'] ?>" class="btn-sm btn-edit">Edit</a>
                            <a href="actions/delete_sale.php?id=<?= $s['sales_id'] ?>" class="btn-sm btn-del" onclick="return confirm('Delete this sale?')">Delete</a>
                        </td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <?php endif; ?>
    </section>
</main>

</body>
</html>