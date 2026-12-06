<?php
require_once 'includes/auth.php';
require_login();

$id = (int)($_GET['id'] ?? 0);
if (!$id) { header('Location: orders_list.php'); exit; }

// Get order header
$stmt = $pdo->prepare(
    "SELECT pu.*, c.customer_name, s.full_name AS staff_name
       FROM purchase pu
       JOIN customer c ON c.customer_id = pu.customer_id
       JOIN staff s    ON s.staff_id    = pu.staff_id
      WHERE pu.purchase_id = ?"
);
$stmt->execute([$id]);
$order = $stmt->fetch();
if (!$order) { header('Location: orders_list.php'); exit; }

// --- SECURITY BLOCK ---
// If the user is a Staff (not Owner), and the order doesn't belong to them, kick them out
if (($_SESSION['role'] ?? 'staff') !== 'owner' && $order['staff_id'] != $_SESSION['staff_id']) {
    header('Location: orders_list.php');
    exit;
}
// ----------------------

// Get order items
$stmt = $pdo->prepare(
    "SELECT pd.*, p.product_name
       FROM purchase_detail pd
       JOIN product p ON p.product_id = pd.product_id
      WHERE pd.purchase_id = ?"
);
$stmt->execute([$id]);
$items = $stmt->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Order #<?= $id ?> | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css">
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1>Order #<?= $order['purchase_id'] ?></h1>
            <p class="muted"><?= date('F j, Y', strtotime($order['purchase_date'])) ?></p>
        </div>
        <a href="orders_list.php" class="btn-primary" style="background:#F0EDE9; color:var(--text); box-shadow:none;">Back to Orders</a>
    </header>

    <div class="stat-grid">
        <div class="stat-card">
            <span class="stat-label">Customer</span>
            <h2><?= htmlspecialchars($order['customer_name']) ?></h2>
        </div>
        <div class="stat-card">
            <span class="stat-label">Staff In Charge</span>
            <h2><?= htmlspecialchars($order['staff_name']) ?></h2>
        </div>
        <div class="stat-card">
            <span class="stat-label">Total Amount</span>
            <h2 class="profit">₱<?= number_format($order['total_amount'], 2) ?></h2>
        </div>
    </div>

    <section class="panel">
        <div class="panel-head"><h3>Items Ordered</h3></div>
        <div class="table-wrap">
            <table>
                <thead>
                    <tr>
                        <th>Product</th>
                        <th>Quantity</th>
                        <th>Subtotal</th>
                    </tr>
                </thead>
                <tbody>
                <?php foreach ($items as $i): ?>
                    <tr>
                        <td><strong><?= htmlspecialchars($i['product_name']) ?></strong></td>
                        <td><?= $i['quantity'] ?></td>
                        <td>₱<?= number_format($i['subtotal'], 2) ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
    </section>
</main>
</body>
</html>