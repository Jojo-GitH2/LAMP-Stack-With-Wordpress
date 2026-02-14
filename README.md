# WordPress + LAMP Automation Project

This project provides a robust Bash script to automate the deployment of a full LAMP stack (Apache, MariaDB, PHP) and WordPress on an Ubuntu environment. It is designed with modularity, security, and idempotency in mind.

## Features

- **Automated LAMP Stack**: Installs and configures Apache, MariaDB, and PHP with all required extensions.
- **Idempotent Database Setup**: Creates databases and users only if they don't already exist, and ensures permissions are correctly applied.
- **SSL Configuration**: Generates a self-signed SSL certificate and configures an Apache VirtualHost with an automatic HTTP-to-HTTPS redirect.
- **Secure WordPress Deployment**:
  - Validates the integrity of the WordPress archive before extraction.
  - Automates `wp-config.php` creation using `sed`.
  - Implements security hardening by setting directory permissions to `750` and file permissions to `640`.
- **Robust Error Handling**: Uses `set -euo pipefail` to ensure the script exits immediately upon any command failure.
- **Logging**: All output is captured in `/var/log/wordpress_setup.log` while being displayed in the terminal.

## Prerequisites

- A fresh Ubuntu VM.
- Root or `sudo` privileges.
- (Optional) If running on a NAT network (e.g., VirtualBox), ensure Port Forwarding is configured for ports 80 (HTTP) and 443 (HTTPS).

## Installation & Usage

1. **Clone or create the script file:**

   ```bash
   nano setup-wordpress.sh
   ```

2. **Paste the script content and make it executable:**

    ```bash
    chmod +x setup-wordpress.sh
    ```

3. **Run the script:**

    ```bash
    sudo ./setup-wordpress.sh
    ```

---

## Deployment Scenarios

Depending on your environment, how you access the final WordPress site will vary. Refer to the scenarios below:

### Scenario A: Cloud Platform (AWS, Azure, DigitalOcean)

If you are running this on a remote Virtual Private Server (VPS) with a Public IP.

- **Script Input:** Enter your Public IP or your Registered Domain (e.g., `34.xx.xx.xx` or `example.com`).

- **Access:** Navigate to `https://your-public-ip` or `https://your-domain.com`.

- **Note:** Ensure the Cloud Provider's Security Group/Firewall allows inbound traffic on ports 80 and 443.

### Scenario B: Local VM - Bridged Network

If your VirtualBox/VMware network is set to "Bridged," the VM gets its own IP from your home router.

- **Script Input:** Use the VM's internal IP (found via `hostname -I`).

- **Access:** From your Windows host browser, go to `https://192.168.xx.xx`.

- **Note:** This is the most seamless way to simulate a real server on a local network.

### Scenario C: Local VM - NAT with Port Forwarding (My Setup)

If you are using NAT and cannot change the network type, you must map ports from Windows to the VM.

- **Configuration:**
  - Map Host Port `8080` -> Guest Port `80`
  - Map Host Port `8443` -> Guest Port `443`
- **Script Input:** Enter `jonah.local`.

- **Local DNS:** Add `127.0.0.1 jonah.local` to your Windows hosts file (`C:\Windows\System32\drivers\etc\hosts`).

- **Access:** Navigate to `https://jonah.local:8443`.

### Scenario D: Direct Local Access (VM Desktop)

If you are using an Ubuntu VM with a GUI (Desktop version) and browsing from within the VM itself.

- **Script Input:** Enter `localhost`.

- **Access:** Open Firefox/Chrome inside the VM and go to `https://localhost`.

- **Note:** No external networking or host file changes are required for this method.

---

## Permissions Logic

The script applies the following permission model for the web root:

- **Owner:** `www-data:www-data` (The Apache user)

- **Directories:** `750` (rwxr-x---)

- **Files:** `640` (rw-r-----)

## Demo

<div>
    <a href="https://www.loom.com/share/f182a79b3ee04b1d8dcfcf0db7504b12">
      <p>Setting Up WordPress on a Linux Server 🚀 - Watch Video</p>
    </a>
    <a href="https://www.loom.com/share/f182a79b3ee04b1d8dcfcf0db7504b12">
      <img style="max-width:300px;" alt="Setting Up WordPress on a Linux Server" src="https://cdn.loom.com/sessions/thumbnails/f182a79b3ee04b1d8dcfcf0db7504b12-a87b225b5b5f47f9-full-play.gif#t=0.1">
    </a>
  </div>

## Project Structure

- `setup-wordpress.sh`: The main automation script.

- `/var/log/wordpress_setup.log`: Log file for troubleshooting.

- `/etc/apache2/sites-available/`: Location of the generated VirtualHost config.

---
**Author:** Jonah Uka

**Date:** February 2026
![alt text](./assets/image.png)
