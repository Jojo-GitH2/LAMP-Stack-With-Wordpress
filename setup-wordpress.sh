#!/bin/bash

set -euo pipefail


LOG_FILE="/var/log/wordpress_setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
       echo -e "${RED}This script must be run as root${NC}" 
       exit 1
    fi
}

get_user_input() {
    echo "---------- WordPress Setup Script ----------"
    read -p "Enter Domain Name (e.g., example.com): " DOMAIN
    read -p "Enter Database Name: " DB_NAME
    read -p "Enter Database Username: " DB_USER
    read -s -p "Enter Database Password: " DB_PASS
    echo ""
}

install_lamp() {
    echo "Installing LAMP stack..."
    apt update
    apt install -y apache2 mariadb-server php libapache2-mod-php php-mysql php-curl php-gd php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip curl
    
    
    systemctl enable apache2
    systemctl start  apache2
    systemctl enable mariadb
    systemctl start mariadb


    echo "Configuring UFW firewall..."
    echo "y" | ufw enable 
    ufw allow 'Apache Full'
    log_success "LAMP stack installed successfully and Firewall configured."
}

setup_database() {
    echo "Setting up MariaDB Database..."
    mariadb -u root <<EOF
CREATE DATABASE IF NOT EXISTS $DB_NAME DEFAULT CHARACTER SET utf8 COLLATE utf8_unicode_ci;
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';
ALTER USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';
FLUSH PRIVILEGES;
EOF

    log_success "Database $DB_NAME and user $DB_USER configured successfully."


}


configure_ssl_and_vhost() {
    echo "Configuring VirtualHost and SSL..."
    WEB_ROOT="/var/www/$DOMAIN"
    mkdir -p "$WEB_ROOT"


    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/ssl/private/apache-selfsigned.key \
        -out /etc/ssl/certs/apache-selfsigned.crt \
        -subj "/C=NG/L=Lagos/O=IT/CN=$DOMAIN"
    
    cat <<EOF > /etc/apache2/sites-available/$DOMAIN.conf
<VirtualHost *:80>
    ServerName $DOMAIN
    Redirect permanent / https://$DOMAIN/
</VirtualHost>

<VirtualHost *:443>
    ServerName $DOMAIN
    DocumentRoot $WEB_ROOT
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/apache-selfsigned.crt
    SSLCertificateKeyFile /etc/ssl/private/apache-selfsigned.key

    <Directory $WEB_ROOT>
        AllowOverride All
    </Directory>
</VirtualHost>
EOF

    a2enmod ssl rewrite
    a2ensite $DOMAIN.conf
    systemctl restart apache2

    log_success "VirtualHost for $DOMAIN configured with self-signed SSL."
}


install_wordpress() {
    echo "Downloading and extracting WordPress..."
    cd /tmp

    if [ ! -f "latest.tar.gz" ] || ! gzip -t latest.tar.gz 2>/dev/null; then
        echo "Valid WordPress archive not found. Downloading..."
        rm -f latest.tar.gz # Remove it if it's corrupt
        curl -L -O https://wordpress.org/latest.tar.gz
    else
        echo "Valid WordPress archive already exists. Skipping download."
    fi
    
    if [ ! -d "/var/www/$DOMAIN" ] || [ -z "$(ls -A /var/www/$DOMAIN)" ]; then
        echo "Deploying WordPress files to /var/www/$DOMAIN..."
        mkdir -p /tmp/wordpress_extracted
        tar xzf latest.tar.gz -C /tmp/wordpress_extracted --strip-components=1
        
        cp /tmp/wordpress_extracted/wp-config-sample.php /tmp/wordpress_extracted/wp-config.php
        sed -i "s/database_name_here/$DB_NAME/" /tmp/wordpress_extracted/wp-config.php
        sed -i "s/username_here/$DB_USER/" /tmp/wordpress_extracted/wp-config.php
        sed -i "s/password_here/$DB_PASS/" /tmp/wordpress_extracted/wp-config.php
        
        mkdir -p "/var/www/$DOMAIN"
        cp -a /tmp/wordpress_extracted/. "/var/www/$DOMAIN/"
        
        rm -rf /tmp/wordpress_extracted
    else
        echo "WordPress directory is not empty. Skipping file deployment."
    fi
    
    echo "Setting permissions for $DOMAIN..."
    chown -R www-data:www-data "/var/www/$DOMAIN"
    find "/var/www/$DOMAIN/" -type d -exec chmod 750 {} \;
    find "/var/www/$DOMAIN/" -type f -exec chmod 640 {} \;
    
    log_success "WordPress deployment and security hardening complete."
}


check_root
get_user_input
install_lamp
setup_database
configure_ssl_and_vhost
install_wordpress

echo -e "\n${GREEN}==============================================${NC}"
echo -e " WordPress Installation Complete!"
echo -e " URL: https://$DOMAIN"
echo -e " Log: $LOG_FILE"
echo -e "${GREEN}==============================================${NC}"