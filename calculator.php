<?php
require_once 'includes/auth.php';
require_login();

// Role Security Block
if (($_SESSION['role'] ?? 'staff') !== 'owner') {
    header('Location: orders.php');
    exit;
}

$user   = current_user();
$editId = isset($_GET['edit']) ? (int)$_GET['edit'] : null;
$existing = null;
$existingItems = [];

if ($editId) {
    $stmt = $pdo->prepare("SELECT * FROM sales WHERE sales_id=? AND staff_id=?");
    $stmt->execute([$editId, $_SESSION['staff_id']]);
    $existing = $stmt->fetch();

    $stmt = $pdo->prepare("SELECT * FROM sales_line_item WHERE sales_id=?");
    $stmt->execute([$editId]);
    $existingItems = $stmt->fetchAll();
}

$today = date('Y-m-d');

// Initialize the tracker
if (!isset($_SESSION['calculated_order_ids'])) {
    $_SESSION['calculated_order_ids'] = [];
}

// 1. Fetch ALL orders for today, including the exact purchase_id
$orderStmt = $pdo->prepare(
    "SELECT pu.purchase_id, pu.customer_id, c.customer_name, 
            p.product_name, pd.quantity, p.cost_price, p.selling_price
       FROM purchase pu
       JOIN customer c ON c.customer_id = pu.customer_id
       JOIN purchase_detail pd ON pd.purchase_id = pu.purchase_id
       JOIN product p          ON p.product_id   = pd.product_id
      WHERE pu.purchase_date = ?"
);
$orderStmt->execute([$today]);
$rawOrders = $orderStmt->fetchAll();

// 2. Filter out orders that have ALREADY been calculated
$todayOrders = [];
$availableCustomers = [];

foreach ($rawOrders as $row) {
    if (!in_array($row['purchase_id'], $_SESSION['calculated_order_ids'])) {
        $todayOrders[] = $row;
        if (!isset($availableCustomers[$row['customer_id']])) {
            $availableCustomers[$row['customer_id']] = [
                'customer_id' => $row['customer_id'],
                'customer_name' => $row['customer_name']
            ];
        }
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Calculate Profits | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=38">
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1 class="word"><?= $existing ? 'Edit Daily Entry' : 'Daily Entry' ?></h1>
            <p class="muted word" style="transition-delay: 0.1s;">Log your dishes to calculate today's profit.</p>
        </div>
        <span class="date-pill word" style="transition-delay: 0.2s;"><?= date('M j, Y') ?></span>
    </header>

    <?php if (!$existing && count($availableCustomers) > 0): ?>
        <div class="panel word" style="transition-delay: 0.2s; border-left:4px solid var(--brand); display:flex; align-items:center; justify-content:space-between; gap:16px; flex-wrap:wrap; margin-bottom: 24px;">
            <div style="flex: 1;">
                <strong>Import Customer Orders</strong>
                <p class="muted small" style="margin-top:4px;">Select a customer to import their pending orders into this calculation sheet.</p>
                
                <select id="customerSelect" style="margin-top: 12px; max-width: 300px;">
                    <option value="">-- Select Customer --</option>
                    <?php foreach ($availableCustomers as $c): ?>
                        <option value="<?= $c['customer_id'] ?>"><?= htmlspecialchars($c['customer_name']) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <button type="button" id="syncBtn" class="btn-primary" onclick="importOrders()" style="background:var(--green);box-shadow:none;">
                Import Selected Orders
            </button>
        </div>
    <?php elseif (!$existing): ?>
        <div class="panel word" style="transition-delay: 0.2s; margin-bottom: 24px;">
            <p class="muted">All customer orders for today have already been calculated.</p>
        </div>
    <?php endif; ?>

    <form action="actions/save_sale.php" method="POST" id="saleForm">
        <input type="hidden" name="edit_id" value="<?= $existing['sales_id'] ?? '' ?>">
        <input type="hidden" name="items_json" id="items_json">
        <input type="hidden" name="synced_order_ids" id="synced_order_ids">
        <input type="hidden" name="sales_date" value="<?= $existing['sales_date'] ?? date('Y-m-d') ?>">

        <div class="panel word" style="transition-delay: 0.3s;">
            <div class="panel-head"><h3>Dishes to Calculate</h3></div>
            <ul id="dishList" class="dish-list" style="min-height: 150px; margin-bottom: 24px;">
                <li class="muted">No dishes imported yet. Select a customer above to begin.</li>
            </ul>

            <div class="totals-box">
                <div>
                    <span class="muted small">NET PROFIT</span>
                    <h2 id="netProfit">₱0.00</h2>
                </div>
                <div class="totals-right">
                    <div>Total Sales <strong id="totalSales">₱0.00</strong></div>
                    <div>Total Capital <strong id="totalCapital">₱0.00</strong></div>
                </div>
            </div>

            <button type="submit" class="btn-primary w-full" style="margin-top: 24px;">Save & Finish</button>
        </div>
    </form>
</main>

<script>
let dishes = <?= json_encode(array_map(fn($i) => [
    'name'    => $i['dish_name'],
    'capital' => (float)$i['capital_per_dish'] * $i['quantity_sold'],
    'price'   => (float)$i['price_per_order'],
    'qty'     => (int)$i['quantity_sold'],
], $existingItems)) ?>;

const todayOrders = <?= json_encode($todayOrders) ?>;
let syncedIds = [];

function render() {
    const list = document.getElementById('dishList');
    list.innerHTML = '';
    let totalSales = 0, totalCapital = 0;
    
    if (dishes.length === 0) {
        list.innerHTML = '<li class="muted" style="padding: 20px 0;">No dishes imported yet. Select a customer above to begin.</li>';
    }

    dishes.forEach((d, i) => {
        const sales = d.price * d.qty;
        totalSales += sales;
        totalCapital += d.capital;
        const li = document.createElement('li');
        li.className = 'dish-item';
        li.innerHTML = `
            <div><strong>${d.name}</strong><div class="muted small">${d.qty} sold @ ₱${d.price.toFixed(2)}</div></div>
            <div class="dish-item-right"><span class="profit">₱${sales.toFixed(2)}</span><button type="button" class="btn-remove" onclick="removeDish(${i})">✕</button></div>`;
        list.appendChild(li);
    });
    document.getElementById('totalSales').textContent   = '₱' + totalSales.toFixed(2);
    document.getElementById('totalCapital').textContent = '₱' + totalCapital.toFixed(2);
    document.getElementById('netProfit').textContent    = '₱' + (totalSales - totalCapital).toFixed(2);
    document.getElementById('items_json').value = JSON.stringify(dishes);
}

function removeDish(i) { dishes.splice(i, 1); render(); }

function importOrders() {
    const selectedCustomer = document.getElementById('customerSelect').value;
    
    if (!selectedCustomer) {
        alert("Please select a customer first.");
        return;
    }
    
    const customerOrders = todayOrders.filter(o => o.customer_id == selectedCustomer);
    if (customerOrders.length === 0) {
        alert("This customer has no pending orders to import.");
        return;
    }

    syncedIds = customerOrders.map(o => o.purchase_id);
    document.getElementById('synced_order_ids').value = JSON.stringify(syncedIds);

    const grouped = {};
    customerOrders.forEach(o => {
        const key = o.product_name;
        const qty = parseInt(o.quantity);
        const cap = parseFloat(o.cost_price) * qty;
        const prc = parseFloat(o.selling_price);
        if (!grouped[key]) { grouped[key] = { name: key, capital: cap, price: prc, qty: qty }; }
        else { grouped[key].qty += qty; grouped[key].capital += cap; }
    });

    Object.values(grouped).forEach(g => {
        const existing = dishes.find(d => d.name.toLowerCase() === g.name.toLowerCase());
        if (existing) { existing.qty += g.qty; existing.capital += g.capital; }
        else { dishes.push(g); }
    });
    
    render();

    const btn = document.getElementById('syncBtn');
    const select = document.getElementById('customerSelect');
    if (btn) { 
        btn.disabled = true; 
        btn.style.opacity = '0.5'; 
        btn.style.cursor = 'not-allowed'; 
        btn.innerHTML = 'Orders Imported'; 
        btn.style.background = 'var(--muted)'; 
    }
    if (select) {
        select.disabled = true;
        select.style.opacity = '0.5';
    }
}
render();
</script>
</body>
</html>