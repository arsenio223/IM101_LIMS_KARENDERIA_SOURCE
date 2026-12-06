<?php
require_once 'includes/auth.php';
require_login();

$role = $_SESSION['role'] ?? 'staff';
$edit = null;

// Only allow Owner to fetch edit data
if ($role === 'owner' && isset($_GET['edit'])) {
    $stmt = $pdo->prepare("SELECT * FROM customer WHERE customer_id = ?");
    $stmt->execute([(int)$_GET['edit']]);
    $edit = $stmt->fetch();
}

// Function 3 Call: fn_get_customer_total
$rows = $pdo->query(
    "SELECT *, fn_get_customer_total(customer_id) AS total_spent 
     FROM customer ORDER BY customer_id DESC"
)->fetchAll();

$msg = $_GET['msg'] ?? '';
$err = $_GET['err'] ?? '';
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Customers | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=6">
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1 class="word">Customers</h1>
            <p class="muted word" style="transition-delay: 0.1s;">Manage your karenderia customers.</p>
        </div>
        <span class="date-pill word" style="transition-delay: 0.2s;"><?= count($rows) ?> total</span>
    </header>

    <?php if ($msg): ?><div class="alert alert-success"><?= htmlspecialchars($msg) ?></div><?php endif; ?>
    <?php if ($err): ?><div class="alert alert-error"><?= htmlspecialchars($err) ?></div><?php endif; ?>

    <div class="cust-grid">
        <!-- Add Customer Form (Visible to BOTH Owner and Staff) -->
        <section class="panel word" style="transition-delay: 0.2s;">
            <h3><?= $edit ? 'Edit Customer' : 'Add New Customer' ?></h3>
            <form action="actions/save_customer.php" method="POST">
                <?php if ($edit): ?>
                    <input type="hidden" name="customer_id" value="<?= $edit['customer_id'] ?>">
                <?php endif; ?>

                <label>Customer Name</label>
                <input type="text" name="customer_name" required value="<?= htmlspecialchars($edit['customer_name'] ?? '') ?>">

                <label>Contact Number</label>
                <input type="text" name="contact_number" required value="<?= htmlspecialchars($edit['contact_number'] ?? '') ?>">

                <button type="submit" class="btn-primary w-full">
                    <?= $edit ? 'Update Customer' : '+ Add Customer' ?>
                </button>
                <?php if ($edit): ?>
                    <a href="customers.php" class="btn-primary w-full" style="background:#eee;color:#444;text-align:center;margin-top:8px;box-shadow:none;">Cancel</a>
                <?php endif; ?>
            </form>
        </section>

        <!-- Customer List (Visible to BOTH) -->
        <section class="panel word" style="transition-delay: 0.3s;">
            <div class="panel-head"><h3>Customer List</h3></div>

            <?php if (!$rows): ?>
                <p class="muted pad">No customers yet. Add one on the left →</p>
            <?php else: ?>
            <div class="table-wrap">
                <table>
                    <thead>
                        <tr>
                            <th>#</th>
                            <th>Name</th>
                            <th>Contact</th>
                            <th>Total Spent</th>
                            <!-- Only show Actions column to Owner -->
                            <?php if ($role === 'owner'): ?><th>Actions</th><?php endif; ?>
                        </tr>
                    </thead>
                    <tbody>
                    <?php foreach ($rows as $r): ?>
                        <tr>
                            <td><?= $r['customer_id'] ?></td>
                            <td><strong><?= htmlspecialchars($r['customer_name']) ?></strong></td>
                            <td><?= htmlspecialchars($r['contact_number']) ?></td>
                            <td class="profit">₱<?= number_format($r['total_spent'], 2) ?></td>
                            
                            <!-- Only Owner sees Edit/Delete -->
                            <?php if ($role === 'owner'): ?>
                            <td class="actions">
                                <a href="customers.php?edit=<?= $r['customer_id'] ?>" class="btn-sm btn-edit">Edit</a>
                                <a href="actions/delete_customer.php?id=<?= $r['customer_id'] ?>"
                                   class="btn-sm btn-del"
                                   onclick="return confirm('Delete this customer?')">Delete</a>
                            </td>
                            <?php endif; ?>
                        </tr>
                    <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
            <?php endif; ?>
        </section>
    </div>
</main>
</body>
</html>