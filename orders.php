<?php
require_once 'includes/auth.php';
require_login();

// Fetch customers + products for the dropdowns
$customers = $pdo->query("SELECT * FROM customer ORDER BY customer_name")->fetchAll();
$products  = $pdo->query(
    "SELECT p.*, COALESCE(i.quantity_on_hand, 0) AS qty
       FROM product p
       LEFT JOIN inventory i ON i.product_id = p.product_id
       ORDER BY p.product_name"
)->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>New Order | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css">
<style>
    .order-grid { display:grid; grid-template-columns:1fr 1fr; gap:24px; align-items:start; }
    @media (max-width: 900px) { .order-grid { grid-template-columns:1fr; } }
    .order-grid label { display:block; font-size:13px; font-weight:600; margin:14px 0 6px; }
    .order-grid input, .order-grid select {
        width:100%; padding:11px 14px; border:1px solid var(--border);
        border-radius:10px; font-size:14px; background:#fff;
    }
    .order-grid input:focus, .order-grid select:focus {
        outline:none; border-color:var(--brand); box-shadow:0 0 0 3px rgba(245,137,106,.15);
    }
</style>
</head>
<body class="app-body">
<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1>New Order</h1>
            <p class="muted">Customer places order → staff manages it → stock decrements.</p>
        </div>
        <a href="orders_list.php" class="btn-primary">View All Orders →</a>
    </header>

    <form action="actions/save_order.php" method="POST" id="orderForm">
        <input type="hidden" name="items_json" id="items_json">

        <div class="order-grid">

            <section class="panel">
                <h3>👤 Customer & Staff</h3>

                <label>Customer</label>
                <select name="customer_id" required>
                    <option value="">-- Select customer --</option>
                    <?php foreach ($customers as $c): ?>
                        <option value="<?= $c['customer_id'] ?>">
                            <?= htmlspecialchars($c['customer_name']) ?>
                            (<?= htmlspecialchars($c['contact_number']) ?>)
                        </option>
                    <?php endforeach; ?>
                </select>

                <label>Staff In Charge</label>
                <input type="text" value="<?= htmlspecialchars(current_user()['full_name']) ?>" disabled>
                <input type="hidden" name="staff_id" value="<?= $_SESSION['staff_id'] ?>">

                <label>Order Date</label>
                <input type="date" name="purchase_date" value="<?= date('Y-m-d') ?>" required>

                <hr style="margin:20px 0;border:none;border-top:1px solid var(--border);">

                <h3>Add Item</h3>
                <label>Product</label>
                <select id="product_select">
                    <option value="">-- Select product --</option>
                    <?php foreach ($products as $p): ?>
                        <option value="<?= $p['product_id'] ?>"
                                data-price="<?= $p['selling_price'] ?>"
                                data-stock="<?= $p['qty'] ?>">
                            <?= htmlspecialchars($p['product_name']) ?>
                            — ₱<?= number_format($p['selling_price'], 2) ?>
                            (<?= (int)$p['qty'] ?> in stock)
                        </option>
                    <?php endforeach; ?>
                </select>

                <label>Quantity</label>
                <input type="number" id="qty" min="1" value="1">

                <button type="button" class="btn-primary w-full" onclick="addItem()">
                    + Add Item to Order
                </button>
            </section>

            <section class="panel">
                <div class="panel-head"><h3>Order Items</h3></div>
                <ul id="itemList" class="dish-list">
                    <li class="muted">No items yet.</li>
                </ul>

                <div class="totals-box">
                    <div>
                        <span class="muted small">TOTAL</span>
                        <h2 id="orderTotal">₱0.00</h2>
                    </div>
                </div>

                <button type="submit" class="btn-primary w-full">Save Order</button>
            </section>
        </div>
    </form>
</main>

<script>
let items = [];
const productSelect = document.getElementById('product_select');

function addItem() {
    const opt = productSelect.options[productSelect.selectedIndex];
    if (!opt.value) { alert('Select a product.'); return; }

    const pid   = parseInt(opt.value);
    const name  = opt.textContent.split('—')[0].trim();
    const price = parseFloat(opt.dataset.price);
    const stock = parseInt(opt.dataset.stock);
    const qty   = parseInt(document.getElementById('qty').value);

    if (qty < 1) { alert('Quantity must be at least 1.'); return; }
    if (qty > stock) { alert('Not enough stock. Only ' + stock + ' left.'); return; }

    items.push({ product_id: pid, name, price, qty });
    document.getElementById('qty').value = 1;
    render();
}

function render() {
    const list = document.getElementById('itemList');
    list.innerHTML = '';
    let total = 0;

    if (items.length === 0) list.innerHTML = '<li class="muted">No items yet.</li>';

    items.forEach((it, i) => {
        total += it.price * it.qty;
        const li = document.createElement('li');
        li.className = 'dish-item';
        li.innerHTML = `
            <div>
                <strong>${it.name}</strong>
                <div class="muted small">${it.qty} × ₱${it.price.toFixed(2)}</div>
            </div>
            <div class="dish-item-right">
                <span class="profit">₱${(it.price*it.qty).toFixed(2)}</span>
                <button type="button" class="btn-remove" onclick="removeItem(${i})">✕</button>
            </div>`;
        list.appendChild(li);
    });

    document.getElementById('orderTotal').textContent = '₱' + total.toFixed(2);
    document.getElementById('items_json').value = JSON.stringify(items);
}

function removeItem(i) { items.splice(i, 1); render(); }
</script>
</body>
</html>