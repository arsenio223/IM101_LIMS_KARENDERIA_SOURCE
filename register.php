<?php
require_once 'config/db.php';

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $name  = trim($_POST['full_name']);
    $email = trim($_POST['email']);
    $pass  = $_POST['password'];
    $conf  = $_POST['confirm_password'];
    $role  = $_POST['role'] ?? 'staff';

    if ($pass !== $conf) {
        $error = 'Passwords do not match.';
    } else {
        $hash = password_hash($pass, PASSWORD_DEFAULT);
        try {
            $stmt = $pdo->prepare("INSERT INTO staff (full_name, email, password, role) VALUES (?, ?, ?, ?)");
            $stmt->execute([$name, $email, $hash, $role]);
            header('Location: index.php');
            exit;
        } catch (PDOException $e) {
            $error = 'Email already registered.';
        }
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Create Account | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=3">
</head>
<body class="auth-body">

<div class="auth-wrapper">
    <div class="auth-left">
        <div class="logo">ProfitTracker</div>
        <div class="auth-left-content">
            <h1>Start tracking your<br>success today.</h1>
            <p>Join food entrepreneurs taking control of their daily profits and growing their business.</p>
        </div>
    </div>

    <div class="auth-right">
        <h2>Create an account</h2>
        <p class="subtitle">Let's get your food business set up.</p>

        <?php if ($error): ?>
            <div class="alert alert-error"><?= htmlspecialchars($error) ?></div>
        <?php endif; ?>

        <form method="POST">
            <label style="margin-bottom: 8px;">Select Account Type</label>
            <div class="role-selector">
                <label class="role-option">
                    <input type="radio" name="role" value="owner" required>
                    <div class="role-box">
                        <div class="radio-circle"></div>
                        <div class="role-text">
                            <span>Owner</span>
                            <small>Admin / Manager</small>
                        </div>
                    </div>
                </label>
                <label class="role-option">
                    <input type="radio" name="role" value="staff" checked required>
                    <div class="role-box">
                        <div class="radio-circle"></div>
                        <div class="role-text">
                            <span>Staff</span>
                            <small>Cashier / Order Taker</small>
                        </div>
                    </div>
                </label>
            </div>

            <label>Full Name</label>
            <input type="text" name="full_name" placeholder="Jane Doe" required>

            <label>Email Address</label>
            <input type="email" name="email" placeholder="hello@example.com" required>

            <label>Password</label>
            <input type="password" name="password" placeholder="••••••••" required>

            <label>Confirm Password</label>
            <input type="password" name="confirm_password" placeholder="••••••••" required>

            <button type="submit" class="btn-primary w-full" style="margin-top: 24px;">Create Account</button>
        </form>

        <p class="alt-action">Already have an account? <a href="index.php">Log in</a></p>
    </div>
</div>

</body>
</html>