<?php
require_once 'includes/auth.php';
require_login();

$role = $_SESSION['role'] ?? 'staff';
$edit = null;

// Only allow Owner to fetch edit data
if ($role === 'owner' && isset($_GET['edit'])) {
    $stmt = $pdo->prepare("SELECT * FROM product WHERE product_id = ?");
    $stmt->execute([(int)$_GET['edit']]);
    $edit = $stmt->fetch();
}

// Function 2 Call
$rows = $pdo->query(
    "SELECT p.*, COALESCE(i.quantity_on_hand, 0) AS qty, fn_get_stock_status(p.product_id) AS stock_status
       FROM product p
       LEFT JOIN inventory i ON i.product_id = p.product_id
       ORDER BY p.product_id DESC"
)->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Products | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=6">
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1 class="word">Products</h1>
            <p class="muted word" style="transition-delay: 0.1s;">Manage your dishes and stock.</p>
        </div>
    </header>

    <!-- Change layout based on role: Owner gets 2 columns, Staff gets 1 column -->
    <div class="<?= $role === 'owner' ? 'prod-grid' : 'panel' ?>">
        
        <!-- ONLY THE OWNER SEES THE ADD/EDIT FORM -->
        <?php if ($role === 'owner'): ?>
        <section class="panel word" style="transition-delay: 0.2s;">
            <h3><?= $edit ? 'Edit Product' : 'Add Product' ?></h3>
            <form action="actions/save_product.php" method="POST">
                <?php if ($edit): ?><input type="hidden" name="product_id" value="<?= $edit['product_id'] ?>"><?php endif; ?>
                
                <label>Name</label>
                <input type="text" name="product_name" required value="<?= htmlspecialchars($edit['product_name'] ?? '') ?>">
                
                <label>Selling Price</label>
                <input type="number" step="0.01" name="selling_price" required value="<?= htmlspecialchars($edit['selling_price'] ?? '') ?>">
                
                <label>Cost Price</label>
                <input type="number" step="0.01" name="cost_price" required value="<?= htmlspecialchars($edit['cost_price'] ?? '') ?>">
                
                <label>Stock (Inventory)</label>
                <input type="number" name="quantity_on_hand" value="<?= htmlspecialchars($edit ? ($edit['qty'] ?? 0) : 0) ?>">
                
                <button type="submit" class="btn-primary w-full"><?= $edit ? 'Update Product' : '+ Add Product' ?></button>
                
                <?php if ($edit): ?>
                    <a href="products.php" class="btn-primary w-full" style="background:#eee;color:#444;text-align:center;margin-top:8px;box-shadow:none;">Cancel</a>
                <?php endif; ?>
            </form>
        </section>
        <?php endif; ?>

        <!-- PRODUCT LIST (VISIBLE TO EVERYONE) -->
        <section class="<?= $role === 'owner' ? 'panel word' : '' ?>" style="transition-delay: 0.3s;">
            <div class="panel-head"><h3>Product List</h3></div>
            <?php if (!$rows): ?>
                <p class="muted pad">No products yet.</p>
            <?php else: ?>
            <div class="table-wrap">
                <table>
                    <thead>
                        <tr><th>Name</th><th>Price</th><th>Stock Status</th>
                        <?php if ($role === 'owner'): ?><th>Actions</th><?php endif; ?>
                        </tr>
                    </thead>
                    <tbody>
                    <?php foreach ($rows as $r): ?>
                        <tr>
                            <td><strong><?= htmlspecialchars($r['product_name']) ?></strong></td>
                            <td>₱<?= number_format($r['selling_price'], 2) ?></td>
                            <td>
                                <span class="badge <?= $r['qty'] > 10 ? 'badge-green' : ($r['qty'] > 0 ? 'badge-orange' : 'badge-red') ?>">
                                    <?= $r['stock_status'] ?> (<?= (int)$r['qty'] ?>)
                                </span>
                            </td>
                            
                            <!-- ONLY THE OWNER SEES THE ACTION BUTTONS -->
                            <?php if ($role === 'owner'): ?>
                            <td class="actions">
                                <a href="products.php?edit=<?= $r['product_id'] ?>" class="btn-sm btn-edit">Edit</a>
                                
                                <form action="actions/restock.php" method="POST" style="display:inline;">
                                    <input type="hidden" name="product_id" value="<?= $r['product_id'] ?>">
                                    <input type="hidden" name="qty" value="10">
                                    <button type="submit" class="btn-sm" style="color:var(--green);">+ Restock</button>
                                </form>
                                
                                <a href="actions/delete_product.php?id=<?= $r['product_id'] ?>" class="btn-sm btn-del" onclick="return confirm('Delete this product?')">Delete</a>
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