[INSTALLER-README.md](https://github.com/user-attachments/files/28650345/INSTALLER-README.md)
# 🚀 Digital Store - Auto Installer

Script otomatis untuk deploy digital-store ke VPS Ubuntu baru dalam hitungan menit.

## 📋 Yang Dibutuhkan

1. **VPS Ubuntu 22.04/24.04** dengan akses root/sudo
2. **Domain** yang sudah diarahkan (A record) ke IP VPS
3. **API Key dari Pakasir** untuk payment gateway
4. **Email valid** untuk SSL certificate notifications

## 🎯 Cara Pakai

### Opsi 1: Upload Manual (Recommended untuk VPS baru)

1. **Upload folder project ke VPS:**
   ```bash
   # Dari komputer lokal (Windows)
   scp -r "C:\Users\Endka ID\digital-store" root@IP_VPS:/root/
   ```

2. **Login ke VPS:**
   ```bash
   ssh root@IP_VPS
   ```

3. **Jalankan installer:**
   ```bash
   cd /root/digital-store
   chmod +x install-vps.sh
   sudo bash install-vps.sh
   ```

4. **Ikuti prompts:**
   - Domain name (contoh: toko.example.com)
   - Email untuk SSL
   - PAKASIR_API_KEY (dari akun Pakasir)
   - PAKASIR_PROJECT_SLUG (default: endka)
   - Admin username & password
   - Telegram Bot Token (opsional)

5. **Tunggu proses selesai** (± 5-10 menit)

### Opsi 2: Clone dari Git (Jika sudah push ke repository)

1. **Login ke VPS:**
   ```bash
   ssh root@IP_VPS
   ```

2. **Clone repository:**
   ```bash
   cd /root
   git clone <URL_REPO_ANDA> digital-store
   cd digital-store
   ```

3. **Jalankan installer:**
   ```bash
   chmod +x install-vps.sh
   sudo bash install-vps.sh
   ```

## 🔄 Apa yang Dilakukan Script?

Script ini secara otomatis:
1. ✅ Update sistem & install dependencies (curl, git, nginx)
2. ✅ Install Node.js 20 (via NodeSource)
3. ✅ Install PM2 (process manager)
4. ✅ Copy files ke `/var/www/digital-store`
5. ✅ Install npm dependencies
6. ✅ Build frontend (Vite)
7. ✅ Generate secure admin token
8. ✅ Create production .env file
9. ✅ Start aplikasi dengan PM2
10. ✅ Configure PM2 auto-startup
11. ✅ Setup Nginx reverse proxy
12. ✅ Install SSL certificate (Let's Encrypt)
13. ✅ Enable firewall (port 22, 80, 443)
14. ✅ Test deployment

## 📝 Contoh Input Saat Install

```
Domain: endka-stores.my.id
Email untuk SSL: admin@endka-stores.my.id
PAKASIR_API_KEY: pak_live_xxxxxxxxxxxxx
PAKASIR_PROJECT_SLUG: endka
Admin Username: admin
Admin Password: ********** (min 8 karakter)
Telegram Bot Token: (kosong jika tidak pakai)
Telegram Chat ID: @endkastores
Install directory: /var/www/digital-store (tekan Enter untuk default)
```

## ⚡ Deployment Cepat (Express Mode)

Jika Anda sudah familiar, gunakan one-liner ini:

```bash
# Upload & deploy sekaligus
scp -r "C:\Users\Endka ID\digital-store" root@IP_VPS:/root/ && \
ssh root@IP_VPS "cd /root/digital-store && chmod +x install-vps.sh && bash install-vps.sh"
```

## 🔧 Post-Installation

Setelah instalasi selesai, website langsung live di `https://domain-anda.com`

### Login Admin
- URL: `https://domain-anda.com/admin`
- Username: (yang Anda set saat install)
- Password: (yang Anda set saat install)

### Management Commands

```bash
# Check status
pm2 status

# View logs
pm2 logs endka-store

# Restart aplikasi
pm2 restart endka-store

# Edit .env
nano /var/www/digital-store/.env
pm2 restart endka-store  # restart setelah edit

# Check nginx
systemctl status nginx
nginx -t

# View SSL certificate info
certbot certificates
```

## 🔐 Keamanan

Script otomatis:
- Generate secure admin token (64 char random hex)
- Set .env permissions ke 600 (hanya root baca)
- Enable firewall (ufw)
- Setup HTTPS dengan redirect otomatis
- Configure security headers

## 💾 Backup Database

**PENTING:** Setup auto-backup setelah install:

```bash
# Edit crontab
crontab -e

# Tambahkan baris ini (backup setiap jam 2 pagi):
0 2 * * * tar -czf ~/backup-$(date +\%F).tar.gz -C /var/www/digital-store/server data

# Backup manual:
tar -czf ~/backup-$(date +\%F).tar.gz -C /var/www/digital-store/server data
```

## 🆘 Troubleshooting

### Script error: "package.json not found"
- Pastikan Anda menjalankan script dari dalam folder project
- Atau upload folder project dulu ke VPS

### Domain tidak resolve
- Cek DNS A record sudah pointing ke IP VPS
- Tunggu 5-10 menit untuk DNS propagation
- Test: `nslookup domain-anda.com`

### SSL certificate gagal
- Pastikan domain sudah resolve ke IP VPS
- Port 80 harus terbuka dan accessible dari internet
- Cek logs: `tail -f /var/log/letsencrypt/letsencrypt.log`

### Aplikasi tidak jalan
- Cek PM2 logs: `pm2 logs endka-store`
- Cek .env file: `cat /var/www/digital-store/.env`
- Restart: `pm2 restart endka-store`

### Nginx error
- Test config: `nginx -t`
- Cek logs: `tail -f /var/log/nginx/error.log`
- Restart: `systemctl restart nginx`

## 🔄 Update Aplikasi

Jika ada perubahan kode:

```bash
cd /var/www/digital-store
git pull  # atau upload file baru
npm install  # jika ada dependency baru
npm run build  # rebuild frontend
pm2 restart endka-store
```

## 📊 Monitoring

```bash
# Real-time logs
pm2 logs endka-store --lines 50

# Monitoring dashboard
pm2 monit

# System resources
htop
df -h  # disk space
free -h  # memory
```

## ✨ Fitur Tambahan

Script ini juga support:
- Custom install directory
- Telegram notifications (opsional)
- DigitalOcean VPS auto-provision (opsional)
- Multiple domains (edit manual di nginx config)

## 📞 Support

Jika ada masalah, cek file `DEPLOY.md` untuk troubleshooting detail atau hubungi developer.

---

**Pro Tip:** Simpan credentials Anda (admin password, API keys) di tempat aman seperti password manager!
