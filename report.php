<?php
require_once 'includes/auth.php';
require_login();

if (($_SESSION['role'] ?? 'staff') !== 'owner') {
    header('Location: orders.php');
    exit;
}

$from = $_GET['from'] ?? date('Y-m-01');
$to   = $_GET['to']   ?? date('Y-m-d');

$stmt = $pdo->prepare("SELECT * FROM sales WHERE staff_id = ? AND sales_date BETWEEN ? AND ? ORDER BY sales_date ASC");
$stmt->execute([$_SESSION['staff_id'], $from, $to]);
$sales = $stmt->fetchAll();

$totalSales  = 0;
$totalProfit = 0;
foreach ($sales as $s) { $totalSales += $s['total_sales']; $totalProfit += $s['total_profit']; }
$totalCapital = $totalSales - $totalProfit;
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Sales Report | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css">
<style>
    @media print { .sidebar, .page-head .btn-primary, .filter-panel, .no-print { display: none !important; } .app-body { display: block; background: #fff; } .container { padding: 0; max-width: 100%; } .panel { border: none; box-shadow: none; padding: 0; } table { font-size: 12px; } }
</style>
</head>
<body class="app-body">
<?php include 'includes/header.php'; ?>
<main class="container">
    <header class="page-head">
        <div>
            <h1>Sales Report</h1>
            <p class="muted">Printable summary of your daily profits.</p>
        </div>
        <button onclick="window.print()" class="btn-primary no-print">Print Report</button>
    </header>

    <div class="panel filter-panel" style="display:flex; gap:16px; align-items:flex-end; flex-wrap:wrap;">
        <div>
            <label style="display:block; font-size:13px; font-weight:600; margin-bottom:8px;">From Date</label>
            <input type="date" name="from" value="<?= $from ?>" onchange="window.location='report.php?from='+this.value+'&to=<?= $to ?>'" style="padding:10px 14px; border:1px solid var(--border-strong); border-radius:10px; font-family:inherit;">
        </div>
        <div>
            <label style="display:block; font-size:13px; font-weight:600; margin-bottom:8px;">To Date</label>
            <input type="date" name="to" value="<?= $to ?>" onchange="window.location='report.php?from=<?= $from ?>&to='+this.value" style="padding:10px 14px; border:1px solid var(--border-strong); border-radius:10px; font-family:inherit;">
        </div>
        <div style="flex:1;"></div>
        <div class="badge badge-green" style="font-size:13px; padding:10px 16px;"><?= count($sales) ?> days recorded</div>
    </div>

    <section class="panel">
        <div style="text-align:center; margin-bottom:32px;" class="only-print">
            <h2 style="margin-bottom:8px;">Lim's Karenderia</h2>
            <p class="muted">Daily Sales & Profit Report</p>
            <p class="muted small"><?= date('M j, Y', strtotime($from)) ?> — <?= date('M j, Y', strtotime($to)) ?></p>
        </div>

        <?php if (!$sales): ?>
            <p class="muted pad" style="text-align:center;">No records found for this date range.</p>
        <?php else: ?>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Date</th><th>Total Sales</th><th>Total Capital</th><th>Net Profit</th></tr></thead>
                <tbody>
                <?php foreach ($sales as $s): ?>
                    <tr>
                        <td><strong><?= date('M j, Y', strtotime($s['sales_date'])) ?></strong></td>
                        <td>₱<?= number_format($s['total_sales'], 2) ?></td>
                        <td>₱<?= number_format($s['total_sales'] - $s['total_profit'], 2) ?></td>
                        <td><span class="profit">+₱<?= number_format($s['total_profit'], 2) ?></span></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
                <tfoot>
                    <tr style="border-top: 2px solid var(--border-strong); font-weight: 600;">
                        <td style="padding-top: 20px;">GRAND TOTAL</td>
                        <td style="padding-top: 20px;">₱<?= number_format($totalSales, 2) ?></td>
                        <td style="padding-top: 20px;">₱<?= number_format($totalCapital, 2) ?></td>
                        <td style="padding-top: 20px; color: var(--green);">₱<?= number_format($totalProfit, 2) ?></td>
                    </tr>
                </tfoot>
            </table>
        </div>
        <?php endif; ?>
    </section>
</main>
<style> @media screen { .only-print { display: none; } } </style>
</body>
</html>