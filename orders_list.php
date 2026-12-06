<?php
require_once 'includes/auth.php';
require_login();

$role    = $_SESSION['role'] ?? 'staff';
$staffId = $_SESSION['staff_id'];

// 1. Fetch Orders based on Role
if ($role === 'owner') {
    // Owner sees ALL orders, including the staff name
    $stmt = $pdo->prepare(
        "SELECT pu.*, c.customer_name, s.full_name AS staff_name,
                (SELECT COUNT(*) FROM purchase_detail pd WHERE pd.purchase_id = pu.purchase_id) AS items
           FROM purchase pu
           JOIN customer c ON c.customer_id = pu.customer_id
           JOIN staff    s ON s.staff_id    = pu.staff_id
           ORDER BY pu.purchase_id DESC"
    );
    $stmt->execute();
} else {
    // Staff only sees THEIR OWN orders
    $stmt = $pdo->prepare(
        "SELECT pu.*, c.customer_name, s.full_name AS staff_name,
                (SELECT COUNT(*) FROM purchase_detail pd WHERE pd.purchase_id = pu.purchase_id) AS items
           FROM purchase pu
           JOIN customer c ON c.customer_id = pu.customer_id
           JOIN staff    s ON s.staff_id    = pu.staff_id
           WHERE pu.staff_id = ?
           ORDER BY pu.purchase_id DESC"
    );
    $stmt->execute([$staffId]);
}
$orders = $stmt->fetchAll();

$msg = $_GET['msg'] ?? '';
$err = $_GET['err'] ?? '';
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Orders | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css">
</head>
<body class="app-body">
<?php include 'includes/header.php'; ?>
<main class="container">
    <header class="page-head">
        <div>
            <h1>Orders</h1>
            <p class="muted">
                <?php if ($role === 'owner'): ?>
                    All customer orders across all staff.
                <?php else: ?>
                    Your processed orders.
                <?php endif; ?>
            </p>
        </div>
        <a href="orders.php" class="btn-primary">+ New Order</a>
    </header>

    <?php if ($msg): ?><div class="alert alert-success"><?= htmlspecialchars($msg) ?></div><?php endif; ?>
    <?php if ($err): ?><div class="alert alert-error"><?= htmlspecialchars($err) ?></div><?php endif; ?>

    <section class="panel">
        <?php if (!$orders): ?>
            <p class="muted pad">No orders found. <a href="orders.php">Create the first one</a>.</p>
        <?php else: ?>
        <div class="table-wrap">
            <table>
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Date</th>
                        <th>Customer</th>
                        <?php if ($role === 'owner'): ?>
                            <th>Staff</th>
                        <?php endif; ?>
                        <th>Items</th>
                        <th>Total</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                <?php foreach ($orders as $o): ?>
                    <tr>
                        <td>#<?= $o['purchase_id'] ?></td>
                        <td><?= date('M j, Y', strtotime($o['purchase_date'])) ?></td>
                        <td><strong><?= htmlspecialchars($o['customer_name']) ?></strong></td>
                        <?php if ($role === 'owner'): ?>
                            <td><?= htmlspecialchars($o['staff_name']) ?></td>
                        <?php endif; ?>
                        <td><?= $o['items'] ?> item<?= $o['items'] != 1 ? 's' : '' ?></td>
                        <td class="profit">₱<?= number_format($o['total_amount'], 2) ?></td>
                        <td class="actions">
                            <a href="order_details.php?id=<?= $o['purchase_id'] ?>" class="btn-sm">View</a>
                            <a href="actions/delete_order.php?id=<?= $o['purchase_id'] ?>" class="btn-sm" onclick="return confirm('Delete this order? The items will be refunded to inventory.')">Delete</a>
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