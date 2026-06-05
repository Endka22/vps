#!/bin/bash
#
# Digital Store VPS Installer
# Script otomatis untuk deploy digital-store ke VPS Ubuntu
#
# Cara pakai:
# 1. Upload folder project ke VPS atau clone dari git
# 2. Jalankan: sudo bash install-vps.sh
#

set -e  # Exit on error

echo "=========================================="
echo "  Digital Store VPS Installer"
echo "=========================================="
echo ""

# Cek jika sudah root
if [ "$EUID" -ne 0 ]; then 
   echo "Error: Script ini harus dijalankan sebagai root (gunakan sudo)"
   exit 1
fi

# Tanya konfigurasi
echo "=== Konfigurasi Deployment ==="
read -p "Domain (contoh: toko.example.com): " DOMAIN
read -p "Email untuk SSL certificate: " SSL_EMAIL
read -p "PAKASIR_API_KEY: " PAKASIR_KEY
read -p "PAKASIR_PROJECT_SLUG (default: endka): " PAKASIR_SLUG
PAKASIR_SLUG=${PAKASIR_SLUG:-endka}
read -p "Admin Username (default: admin): " ADMIN_USER
ADMIN_USER=${ADMIN_USER:-admin}
read -sp "Admin Password (min 8 karakter): " ADMIN_PASS
echo ""
read -p "Telegram Bot Token (kosongkan jika tidak pakai): " TELEGRAM_TOKEN
read -p "Telegram Chat ID (contoh: @channelname): " TELEGRAM_CHAT
read -p "Install ke direktori (default: /var/www/digital-store): " INSTALL_DIR
INSTALL_DIR=${INSTALL_DIR:-/var/www/digital-store}

echo ""
echo "=== Konfirmasi Konfigurasi ==="
echo "Domain: $DOMAIN"
echo "Email: $SSL_EMAIL"
echo "Install Dir: $INSTALL_DIR"
echo "Admin User: $ADMIN_USER"
echo "PAKASIR Slug: $PAKASIR_SLUG"
echo ""
read -p "Lanjutkan instalasi? (y/n): " CONFIRM
if [ "$CONFIRM" != "y" ]; then
    echo "Instalasi dibatalkan."
    exit 0
fi

echo ""
echo "=== Step 1: Update System & Install Dependencies ==="
apt update
apt install -y curl git nginx certbot python3-certbot-nginx

echo ""
echo "=== Step 2: Install Node.js 20 ==="
if ! command -v node &> /dev/null || [[ $(node -v) != v20* ]]; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt remove -y libnode-dev 2>/dev/null || true
    apt install -y nodejs
fi
echo "Node.js version: $(node -v)"
echo "npm version: $(npm -v)"

echo ""
echo "=== Step 3: Install PM2 ==="
if ! command -v pm2 &> /dev/null; then
    npm install -g pm2
fi
echo "PM2 version: $(pm2 -v)"

echo ""
echo "=== Step 4: Setup Application Directory ==="
mkdir -p "$INSTALL_DIR"

# Jika script ini dijalankan dari dalam folder project, copy files
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if [ -f "$SCRIPT_DIR/package.json" ] && [ "$SCRIPT_DIR" != "$INSTALL_DIR" ]; then
    echo "Copying files dari $SCRIPT_DIR ke $INSTALL_DIR..."
    rsync -av --exclude='node_modules' --exclude='.git' --exclude='*.log' \
          "$SCRIPT_DIR/" "$INSTALL_DIR/"
fi

cd "$INSTALL_DIR"

# Cek apakah file penting ada
if [ ! -f "package.json" ]; then
    echo "Error: package.json tidak ditemukan di $INSTALL_DIR"
    echo "Pastikan folder project sudah ada atau upload dulu ke VPS."
    exit 1
fi

echo ""
echo "=== Step 5: Install NPM Dependencies ==="
npm install --production

echo ""
echo "=== Step 6: Build Frontend ==="
if [ -f "vite.config.js" ]; then
    npm run build
fi

echo ""
echo "=== Step 7: Generate Admin Token ==="
ADMIN_TOKEN=$(openssl rand -hex 32)
echo "Generated secure admin token: ${ADMIN_TOKEN:0:16}..."

echo ""
echo "=== Step 8: Create .env File ==="
cat > .env << EOF
PAKASIR_API_KEY=$PAKASIR_KEY
PAKASIR_PROJECT_SLUG=$PAKASIR_SLUG
PAKASIR_PAYMENT_METHOD=qris
ADMIN_USERNAME=$ADMIN_USER
ADMIN_PASSWORD=$ADMIN_PASS
ADMIN_TOKEN=$ADMIN_TOKEN
TELEGRAM_BOT_TOKEN=$TELEGRAM_TOKEN
TELEGRAM_CHAT_ID=$TELEGRAM_CHAT
HOST=127.0.0.1
PORT=3001
CORS_ORIGIN=https://$DOMAIN

# Fitur VPS (opsional)
DO_STORE_TOKEN=
DO_MAX_DROPLETS=50
VPS_USD_TO_IDR=17000
VPS_MARGIN=1.6
VPS_GRACE_HOURS=48
EOF

chmod 600 .env
echo ".env file created and secured (600 permissions)"

echo ""
echo "=== Step 9: Start Application with PM2 ==="
pm2 delete endka-store 2>/dev/null || true
pm2 start ecosystem.config.cjs
pm2 save
pm2 startup systemd -u root --hp /root | grep "sudo" | bash || true

sleep 2
pm2 status

echo ""
echo "=== Step 10: Configure Nginx ==="
cat > /etc/nginx/sites-available/digital-store << EOF
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;

    client_max_body_size 5M;

    location / {
        proxy_pass http://127.0.0.1:3001;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

ln -sf /etc/nginx/sites-available/digital-store /etc/nginx/sites-enabled/digital-store
nginx -t
systemctl reload nginx

echo ""
echo "=== Step 11: Setup SSL Certificate ==="
echo "Requesting SSL certificate untuk $DOMAIN..."
certbot --nginx -d "$DOMAIN" \
    --non-interactive \
    --agree-tos \
    --email "$SSL_EMAIL" \
    --redirect

echo ""
echo "=== Step 12: Enable Firewall ==="
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
echo "y" | ufw enable || true

echo ""
echo "=== Step 13: Test Deployment ==="
sleep 2
echo "Testing PM2 status..."
pm2 status | grep endka-store

echo ""
echo "Testing HTTPS..."
curl -I "https://$DOMAIN/" 2>&1 | head -5

echo ""
echo "=========================================="
echo "  ✅ Deployment Selesai!"
echo "=========================================="
echo ""
echo "Website Anda sudah live di: https://$DOMAIN"
echo ""
echo "=== Informasi Penting ==="
echo "- Install directory: $INSTALL_DIR"
echo "- Admin username: $ADMIN_USER"
echo "- Admin password: $ADMIN_PASS"
echo "- Admin login: https://$DOMAIN/admin"
echo "- SSL expires: $(date -d '+90 days' '+%Y-%m-%d')"
echo "- SSL auto-renews: Yes (certbot timer)"
echo ""
echo "=== Useful Commands ==="
echo "Check status: pm2 status"
echo "View logs: pm2 logs endka-store"
echo "Restart app: pm2 restart endka-store"
echo "Check nginx: systemctl status nginx"
echo "Edit .env: nano $INSTALL_DIR/.env"
echo ""
echo "=== IMPORTANT: Backup Database ==="
echo "Data disimpan di: $INSTALL_DIR/server/data/"
echo "Setup auto-backup dengan cron:"
echo "  crontab -e"
echo "  0 2 * * * tar -czf ~/backup-\$(date +\\%F).tar.gz -C $INSTALL_DIR/server data"
echo ""
echo "Instalasi selesai! Enjoy 🎉"
