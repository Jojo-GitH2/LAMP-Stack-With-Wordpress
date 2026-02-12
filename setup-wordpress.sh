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
    apt install -y apache2 mariadb-server php libapache2-mod-php php-mysql php-curl php-gd php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip
    
    
    systemctl enable apache2
    systemctl start  apache2
    systemctl enable mariadb
    systemctl start mariadb


    echo "Configuring UFW firewall..."
    ufw enable 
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


check_root
get_user_input
install_lamp
setup_database
configure_ssl_and_vhost
# install_wordpress

echo -e "\n${GREEN}==============================================${NC}"
echo -e " WordPress Installation Complete!"
echo -e " URL: https://$DOMAIN"
echo -e " Log: $LOG_FILE"
echo -e "${GREEN}==============================================${NC}"