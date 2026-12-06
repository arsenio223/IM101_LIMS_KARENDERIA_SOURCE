<?php
require_once 'config/db.php';
if (isset($_SESSION['staff_id'])) { 
    if (($_SESSION['role'] ?? 'staff') === 'owner') { header('Location: dashboard.php'); } 
    else { header('Location: orders.php'); }
    exit; 
}

$error = '';
$selected_role = $_POST['role'] ?? 'owner';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $email = trim($_POST['email'] ?? '');
    $pass  = $_POST['password'] ?? '';
    $role  = $_POST['role'] ?? 'owner';

    $stmt = $pdo->prepare("SELECT * FROM staff WHERE email = ? AND role = ?");
    $stmt->execute([$email, $role]);
    $user = $stmt->fetch();

    if ($user && password_verify($pass, $user['password'])) {
        $_SESSION['staff_id']  = $user['staff_id'];
        $_SESSION['full_name'] = $user['full_name'];
        $_SESSION['role']      = $user['role'];
        
        if ($user['role'] === 'owner') { header('Location: dashboard.php'); } 
        else { header('Location: orders.php'); }
        exit;
    }
    $error = 'Invalid credentials or wrong account type selected.';
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Log In | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=3">
</head>
<body class="auth-body">

<div class="auth-wrapper">
    <div class="auth-left">
        <div class="logo">ProfitTracker</div>
        <div class="auth-left-content">
            <h1>Track your daily<br>profits with ease.</h1>
            <p>Log your sales, calculate food costs, and see your business grow — day by day.</p>
        </div>
    </div>

    <div class="auth-right">
        <h2>Welcome back</h2>
        <p class="subtitle">Enter your details to sign in.</p>

        <?php if ($error): ?>
            <div class="alert alert-error"><?= htmlspecialchars($error) ?></div>
        <?php endif; ?>

        <form method="POST">
            <label style="margin-bottom: 8px;">Select Account Type</label>
            <div class="role-selector">
                <label class="role-option">
                    <input type="radio" name="role" value="owner" <?= $selected_role === 'owner' ? 'checked' : '' ?> required>
                    <div class="role-box">
                        <div class="radio-circle"></div>
                        <div class="role-text">
                            <span>Owner</span>
                            <small>Admin / Manager</small>
                        </div>
                    </div>
                </label>
                <label class="role-option">
                    <input type="radio" name="role" value="staff" <?= $selected_role === 'staff' ? 'checked' : '' ?> required>
                    <div class="role-box">
                        <div class="radio-circle"></div>
                        <div class="role-text">
                            <span>Staff</span>
                            <small>Cashier / Order Taker</small>
                        </div>
                    </div>
                </label>
            </div>

            <label>Email Address</label>
            <input type="email" name="email" placeholder="Enter your email" required value="<?= htmlspecialchars($_POST['email'] ?? '') ?>">

            <label>Password</label>
            <input type="password" name="password" placeholder="••••••••" required>

            <button type="submit" class="btn-primary w-full" style="margin-top: 24px;">Log In</button>
        </form>

        <p class="alt-action">Don't have an account? <a href="register.php">Create Account</a></p>
    </div>
</div>

</body>
</html>