<?php 
$u = current_user(); 
$role = $_SESSION['role'] ?? 'staff'; 
?>
<aside class="sidebar">
    <!-- Brand & Logo -->
    <div class="brand" style="display: flex; align-items: center; gap: 10px; margin: 0 12px 16px;">
        <div style="width: 28px; height: 28px; background: linear-gradient(135deg, var(--brand), #FF8E6B); border-radius: 8px; box-shadow: 0 4px 12px rgba(255,107,74,0.25); flex-shrink: 0;"></div>
        <span style="font-weight: 700; font-size: 18px; letter-spacing: -0.02em; color: var(--text);">ProfitTracker</span>
    </div>
    
    <!-- Dynamic Role Badge -->
    <div style="margin: 0 12px 24px;">
        <span class="badge <?= $role === 'owner' ? 'badge-orange' : 'badge-green' ?>" style="width: 100%; text-align: center; padding: 6px; font-size: 11px; letter-spacing: 0.05em; display: block; border-radius: 6px;">
            <?= $role === 'owner' ? 'OWNER ACCOUNT' : 'STAFF ACCOUNT' ?>
        </span>
    </div>

    <nav>
        <?php if ($role === 'owner'): ?>
            <a href="dashboard.php" class="<?= basename($_SERVER['PHP_SELF'])=='dashboard.php'?'active':'' ?>">Dashboard</a>
            <a href="calculator.php" class="<?= basename($_SERVER['PHP_SELF'])=='calculator.php'?'active':'' ?>">Calculate Profits</a>
            <a href="report.php" class="<?= basename($_SERVER['PHP_SELF'])=='report.php'?'active':'' ?>">Sales Report</a>
        <?php endif; ?>
        
        <a href="orders.php" class="<?= basename($_SERVER['PHP_SELF'])=='orders.php'?'active':'' ?>">New Order</a>
        <a href="orders_list.php" class="<?= basename($_SERVER['PHP_SELF'])=='orders_list.php'?'active':'' ?>">Orders</a>
        <a href="products.php" class="<?= basename($_SERVER['PHP_SELF'])=='products.php'?'active':'' ?>">Products</a>
        <a href="customers.php" class="<?= basename($_SERVER['PHP_SELF'])=='customers.php'?'active':'' ?>">Customers</a>
        <a href="update_staff.php" class="<?= basename($_SERVER['PHP_SELF'])=='update_staff.php'?'active':'' ?>">My Profile</a>
    </nav>
    <a href="logout.php" class="logout">Log out</a>
</aside>

<!-- Custom Cursor HTML -->
<div class="cursor-wrapper" id="cursorWrapper">
    <div class="cursor-ring" id="cursorRing"></div>
    <div class="cursor-dot" id="cursorDot"></div>
</div>

<!-- Universal Scripts -->
<script>
document.addEventListener("DOMContentLoaded", () => {
    // 1. Custom Cursor Logic
    if (matchMedia("(pointer: fine)").matches) {
        const wrapper = document.getElementById('cursorWrapper');
        const ring = document.getElementById('cursorRing');
        const dot = document.getElementById('cursorDot');
        if(wrapper) {
            let mx = window.innerWidth / 2, my = window.innerHeight / 2;
            let cx = mx, cy = my;
            
            window.addEventListener('pointermove', (e) => {
                mx = e.clientX; my = e.clientY;
                wrapper.style.opacity = '1';
            });
            
            document.addEventListener('pointerover', (e) => {
                if (e.target.closest('a, button, [data-cursor-label]')) {
                    wrapper.classList.add('cursor-hover');
                } else {
                    wrapper.classList.remove('cursor-hover');
                }
            });
            
            function cursorLoop() {
                cx += (mx - cx) * 0.2;
                cy += (my - cy) * 0.2;
                wrapper.style.transform = `translate3d(${cx}px, ${cy}px, 0)`;
                requestAnimationFrame(cursorLoop);
            }
            cursorLoop();
        }
    }

    // 2. Word Reveal Animation
    setTimeout(() => {
        document.querySelectorAll('.word').forEach(word => {
            word.classList.add('reveal');
        });
    }, 100);
});
</script>