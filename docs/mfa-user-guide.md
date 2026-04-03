# MFA User Guide — FLY Transport ERP

**For:** End users of the FLY Transport ERP system
**Applies to:** All user accounts (admin and standard users)

---

## What is MFA?

Multi-Factor Authentication (MFA) adds an extra layer of security to your account. After entering your password, you must also enter a time-based one-time code from an authenticator app on your phone.

---

## First-Time Setup

### Step 1: Install an Authenticator App

Download one of these free apps on your smartphone:

- **Google Authenticator** (iOS / Android)
- **Microsoft Authenticator** (iOS / Android)
- **Authy** (iOS / Android / Desktop)

### Step 2: Log In to FLY ERP

1. Open your browser and navigate to `https://fly-erp.apps-crc.testing` (or the URL provided by your administrator)
2. Enter your **email** and **password**
3. You will be redirected to the MFA setup page

### Step 3: Set Up TOTP

1. On the MFA setup page, you will see a **QR code**
2. Open your authenticator app
3. Tap the **+** button (or "Add Account")
4. Select **"Scan QR Code"**
5. Point your phone camera at the QR code on screen
6. Your authenticator app will display a 6-digit code that changes every 30 seconds
7. Enter the current 6-digit code in the verification field
8. Click **"Activate"**

### Step 4: Save Your Recovery Information

- Write down or securely store the **secret key** shown below the QR code
- This allows you to restore your authenticator if you lose your phone

---

## Daily Login

1. Go to the FLY ERP login page
2. Enter your **email** and **password**
3. When prompted, open your authenticator app
4. Enter the current **6-digit code** displayed
5. Click **"Verify"**

The code changes every 30 seconds. If the code is rejected, wait for the next one.

---

## Troubleshooting

### "Invalid Code" Error

- Make sure you are entering the code for **FLY ERP** (not another service)
- Check that your phone's **clock is correct** (Settings → Date & Time → Set Automatically)
- Wait for the code to refresh and try the new one

### Lost Phone or Authenticator

1. Contact your system administrator (Omar Zairi)
2. The admin will reset your MFA from the Odoo backend:
   - Go to **Settings → Users**
   - Select the affected user
   - Click **"Disable Two-Factor Authentication"**
3. On your next login, you will be prompted to set up MFA again with your new device

### Cannot Access MFA Setup Page

- Clear your browser cache and cookies
- Try an incognito/private browsing window
- Ensure you are using a supported browser (Chrome, Firefox, Edge, Safari)

---

## Security Best Practices

- **Never share** your authenticator codes with anyone
- **Do not screenshot** the QR code or secret key and store it unencrypted
- If you suspect your account is compromised, **change your password immediately** and contact the administrator
- Use a **screen lock** on your phone to protect the authenticator app

---

## Administrator Reference

### Resetting a User's MFA

```
Settings → Users & Companies → Users → [Select User]
→ "Two-Factor Authentication" section → "Disable Two-Factor Authentication"
```

### Checking MFA Status

All users with TOTP enabled will show a shield icon next to their name in the Users list.

### Enforcing MFA

The `mfa_auth` custom module automatically redirects users to the TOTP setup page if they have not yet configured MFA. This enforcement is active for all users except the portal and public users.
