<?php
require_once 'includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
$stmt = $pdo->prepare("SELECT * FROM sales WHERE sales_id=? AND staff_id=?");
$stmt->execute([$id, $_SESSION['staff_id']]);
$sale = $stmt->fetch();
if (!$sale) { header('Location: dashboard.php'); exit; }

$stmt = $pdo->prepare("SELECT * FROM sales_line_item WHERE sales_id=?");
$stmt->execute([$id]);
$items = $stmt->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Sale Details | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css">
</head>
<body class="app-body">
<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1>Daily Report</h1>
            <p class="muted"><?= date('F j, Y', strtotime($sale['sales_date'])) ?></p>
        </div>
        <a href="dashboard.php" class="btn-primary">← Back</a>
    </header>

    <section class="panel">
        <h3>Dishes Sold</h3>
        <div class="table-wrap">
            <table>
                <thead>
                    <tr>
                        <th>Dish</th><th>Capital</th><th>Price</th>
                        <th>Qty</th><th>Line Capital</th><th>Line Sales</th>
                    </tr>
                </thead>
                <tbody>
                <?php foreach ($items as $i): ?>
                    <tr>
                        <td><strong><?= htmlspecialchars($i['dish_name']) ?></strong></td>
                        <td>₱<?= number_format($i['capital_per_dish'],2) ?></td>
                        <td>₱<?= number_format($i['price_per_order'],2) ?></td>
                        <td><?= $i['quantity_sold'] ?></td>
                        <td>₱<?= number_format($i['line_capital'],2) ?></td>
                        <td class="profit">₱<?= number_format($i['line_sales'],2) ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>

        <div class="totals-box">
            <div>
                <span class="muted small">NET PROFIT</span>
                <h2>₱<?= number_format($sale['total_profit'],2) ?></h2>
            </div>
            <div class="totals-right">
                <div>Total Sales <strong>₱<?= number_format($sale['total_sales'],2) ?></strong></div>
                <div>Total Capital <strong>₱<?= number_format($sale['total_sales']-$sale['total_profit'],2) ?></strong></div>
            </div>
        </div>
    </section>
</main>
</body>
</html>