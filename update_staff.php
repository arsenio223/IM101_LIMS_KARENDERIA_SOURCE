<?php
require_once 'includes/auth.php';
require_login();

$user    = current_user();
$role    = $_SESSION['role'] ?? 'staff';
$success = '';
$error   = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'update_profile') {
        $name  = trim($_POST['full_name'] ?? '');
        $email = trim($_POST['email'] ?? '');

        if ($name === '' || $email === '') {
            $error = 'Name and email cannot be empty.';
        } elseif (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            $error = 'Please enter a valid email address.';
        } else {
            try {
                $check = $pdo->prepare("SELECT staff_id FROM staff WHERE email = ? AND staff_id <> ?");
                $check->execute([$email, $user['staff_id']]);

                if ($check->fetch()) {
                    $error = 'That email is already in use by another account.';
                } else {
                    $stmt = $pdo->prepare("UPDATE staff SET full_name = ?, email = ? WHERE staff_id = ?");
                    $stmt->execute([$name, $email, $user['staff_id']]);
                    $_SESSION['full_name'] = $name;
                    $success = 'Profile information updated successfully.';
                    $user = current_user();
                }
            } catch (PDOException $e) {
                $error = 'Update failed: ' . $e->getMessage();
            }
        }
    }

    if ($action === 'change_password') {
        $current = $_POST['current_password'] ?? '';
        $new     = $_POST['new_password']     ?? '';
        $confirm = $_POST['confirm_password'] ?? '';

        if (!password_verify($current, $user['password'])) {
            $error = 'Current password is incorrect.';
        } elseif (strlen($new) < 6) {
            $error = 'New password must be at least 6 characters.';
        } elseif ($new !== $confirm) {
            $error = 'New passwords do not match.';
        } else {
            $hash = password_hash($new, PASSWORD_DEFAULT);
            $stmt = $pdo->prepare("UPDATE staff SET password = ? WHERE staff_id = ?");
            $stmt->execute([$hash, $user['staff_id']]);
            $success = 'Password changed successfully.';
        }
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>My Profile | Lim's Karenderia</title>
<link rel="stylesheet" href="assets/css/style.css?v=7">
<style>
    .avatar-circle {
        width: 56px; height: 56px;
        background: linear-gradient(135deg, var(--brand-light), var(--brand-soft));
        color: var(--brand-dark); border-radius: 50%;
        display: inline-flex; align-items: center; justify-content: center;
        font-size: 22px; font-weight: 700; margin-bottom: 14px;
        border: 1px solid var(--brand-soft);
    }
</style>
</head>
<body class="app-body">

<?php include 'includes/header.php'; ?>

<main class="container">
    <header class="page-head">
        <div>
            <h1 class="word">My Profile</h1>
            <p class="muted word" style="transition-delay: 0.1s;">Manage your account details and password.</p>
        </div>
    </header>

    <?php if ($success): ?><div class="alert alert-success"><?= htmlspecialchars($success) ?></div><?php endif; ?>
    <?php if ($error): ?><div class="alert alert-error"><?= htmlspecialchars($error) ?></div><?php endif; ?>

    <div class="profile-grid">
        <!-- Profile Information -->
        <section class="panel word" style="transition-delay: 0.2s;">
            <div style="display: flex; justify-content: space-between; align-items: flex-start;">
                <div class="avatar-circle">
                    <?= htmlspecialchars(strtoupper(substr($user['full_name'], 0, 1))) ?>
                </div>
                <!-- ROLE BADGE -->
                <span class="badge <?= $role === 'owner' ? 'badge-orange' : 'badge-green' ?>" style="padding: 6px 12px;">
                    <?= $role === 'owner' ? 'OWNER ACCOUNT' : 'STAFF ACCOUNT' ?>
                </span>
            </div>
            
            <div class="panel-head" style="margin-bottom: 6px; margin-top: 12px;">
                <h3>Profile Information</h3>
            </div>
            <p class="muted small" style="margin-bottom: 16px;">Member since <?= date('F Y', strtotime($user['created_at'])) ?></p>

            <form method="POST">
                <input type="hidden" name="action" value="update_profile">
                <label>Full Name</label>
                <input type="text" name="full_name" required value="<?= htmlspecialchars($user['full_name']) ?>">
                <label>Email Address</label>
                <input type="email" name="email" required value="<?= htmlspecialchars($user['email']) ?>">
                <button type="submit" class="btn-primary w-full">Save Changes</button>
            </form>
        </section>

        <!-- Change Password -->
        <section class="panel word" style="transition-delay: 0.3s;">
            <div class="panel-head" style="margin-bottom: 6px;"><h3>Change Password</h3></div>
            <p class="muted small" style="margin-bottom: 16px;">Choose a strong password you don't use elsewhere.</p>

            <form method="POST">
                <input type="hidden" name="action" value="change_password">
                <label>Current Password</label>
                <input type="password" name="current_password" required>
                <label>New Password</label>
                <input type="password" name="new_password" required minlength="6">
                <label>Confirm New Password</label>
                <input type="password" name="confirm_password" required minlength="6">
                <button type="submit" class="btn-primary w-full">Update Password</button>
            </form>
        </section>
    </div>
</main>
</body>
</html>