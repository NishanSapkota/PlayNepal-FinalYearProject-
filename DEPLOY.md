# PlayNepal — Production Docker Containerization & Deployment Guide

This guide details how to build, test locally, and deploy the entire **PlayNepal** multi-service platform using Docker, Docker Compose, and Nginx.

---

## 🏗️ Architecture Overview

```mermaid
flowchart TD
    ClientMobile["📱 Flutter Mobile App (Android/iOS)"]
    ClientBrowser["💻 Browser (Admin & Venue Owner)"]

    Gateway["🚪 Nginx Reverse Proxy (playnepal-gateway:80/443)"]
    Web["🖥️ Web Portal (playnepal-web:80)\nReact Vite SPA"]
    Backend["⚙️ Backend API (playnepal-backend:5000)\nNode.js Express"]
    DB["🗄️ MySQL 8.0 Database (playnepal-db:3306)\nPersistent Storage"]
    VolUploads[("📦 uploads_data Volume\nPhotos, Posters, APK")]
    VolDB[("💾 db_data Volume\nMySQL Tables & Rows")]

    ClientMobile -->|"HTTP/HTTPS /api"| Gateway
    ClientBrowser -->|"HTTP/HTTPS /"| Gateway

    Gateway -->|"Route /api/ & /uploads/"| Backend
    Gateway -->|"Route /"| Web
    Backend -->|"TCP 3306"| DB
    Backend --- VolUploads
    DB --- VolDB
```

| Service | Container Name | Description |
| :--- | :--- | :--- |
| **Gateway** | `playnepal-gateway` | Nginx reverse proxy routing `/api/` to backend and `/` to React frontend. |
| **Backend** | `playnepal-backend` | Node.js / Express REST API with JWT authentication and eSewa payment gateway. |
| **Web Portal** | `playnepal-web` | Lightweight Nginx container serving the built production React Vite dashboard. |
| **Database** | `playnepal-db` | MySQL 8.0 with automated initialization schema and seed data via `init.sql`. |

---

## 🚀 Part 1: Local Testing with Docker

### Prerequisites
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed on Windows/Mac, or Docker Engine on Linux.

### 1. Configure Environment Variables
Copy the example environment template:
```bash
cp .env.example .env
```
*(On Windows PowerShell: `Copy-Item .env.example -Destination .env`)*

You can keep the default credentials for local testing, or adjust them in `.env`.

### 2. Build and Start All Containers
Run from the project root directory:
```bash
docker compose up -d --build
```

### 3. Verify Container Status & Health
```bash
docker compose ps
```
All four containers (`playnepal-gateway`, `playnepal-backend`, `playnepal-web`, `playnepal-db`) should report `Up` or `Up (healthy)`.

### 4. Inspect Live Logs
```bash
# View aggregated logs from all services
docker compose logs -f

# Or check a specific container
docker compose logs -f backend
docker compose logs -f db
```

### 5. Access the Running Services
Open your web browser:
- **Web Portal (Admin & Venue Owner)**: [http://localhost](http://localhost)
- **Backend API Status**: [http://localhost/api/activities](http://localhost/api/activities)
- **Gateway Healthcheck**: [http://localhost/health](http://localhost/health)
- **Direct APK Download**: [http://localhost/app.apk](http://localhost/app.apk)

### 6. Test Default Seed Accounts
| Portal / Role | Email | Password | Access |
| :--- | :--- | :--- | :--- |
| **Super Admin** | `admin@playnepal.com` | `PlayNepalAdmin1` | Full system analytics, venue approvals, owner management |
| **Venue Owner** | `owner@playnepal.com` | `PlayNepalOwner1` | Ground management, daily slot generation, bookings & tournaments |
| **Mobile Player** | `demo@playnepal.com` | `PlayNepal1` | Player matching feed, slot reservation, tournament registration |

---

## 🌐 Part 2: Deployment to a Linux VPS (Ubuntu / Debian)

Follow these steps to host your application on an Ubuntu 22.04 / 24.04 VPS (DigitalOcean, AWS EC2, Hetzner, Linode, etc.).

### Step 1: Initial VPS Setup & Firewall
SSH into your server:
```bash
ssh root@YOUR_SERVER_IP
```

Update packages and configure the UFW firewall:
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl git ufw

# Allow SSH, HTTP, and HTTPS
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable
```

### Step 2: Install Docker and Docker Compose
Run the official Docker convenience script:
```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Verify Docker installation
docker --version
docker compose version
```

### Step 3: Clone Your Repository
```bash
cd /opt
sudo git clone https://github.com/YOUR_USERNAME/FinalYearProject.git playnepal
cd playnepal
```

### Step 4: Configure Production Secrets
Create your production `.env` file:
```bash
cp .env.example .env
nano .env
```

> [!IMPORTANT]
> Change the following in production:
> - `DB_PASSWORD`: Set a secure database password (e.g., generated with `openssl rand -hex 16`).
> - `DB_ROOT_PASSWORD`: Set a secure root MySQL password.
> - `JWT_SECRET`: Set a secure 64-character secret (e.g. `openssl rand -base64 48`).
> - `PUBLIC_DOMAIN`: Set to your public domain name (e.g. `api.playnepal.com` or `playnepal.com`).

### Step 5: Build and Run Containers
```bash
docker compose up -d --build
```

Verify that all services are running and healthy:
```bash
docker compose ps
```

---

## 🔒 Part 3: Enabling Free HTTPS / SSL (Let's Encrypt & Certbot)

Once your domain DNS A-record points to your VPS IP address, enable SSL with Let's Encrypt:

### 1. Request SSL Certificate
Replace `yourdomain.com` with your actual domain:
```bash
docker compose run --rm --entrypoint "\
  certbot certonly --webroot -w /var/www/certbot \
  -d yourdomain.com -d www.yourdomain.com \
  --email your-email@example.com \
  --agree-tos --no-eff-email" gateway
```

### 2. Configure Nginx for HTTPS
Edit `docker/nginx/conf.d/default.conf` on your server to uncomment/add the SSL server block:

```nginx
server {
    listen 80;
    server_name yourdomain.com www.yourdomain.com;

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://$host$request_uri;
    }
}

server {
    listen 443 ssl http2;
    server_name yourdomain.com www.yourdomain.com;

    ssl_certificate /etc/letsencrypt/live/yourdomain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/yourdomain.com/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    location /api/ {
        proxy_pass http://backend_service/api/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }

    location /uploads/ {
        proxy_pass http://backend_service/uploads/;
        proxy_set_header Host $host;
        expires 30d;
    }

    location = /app.apk {
        proxy_pass http://backend_service/app.apk;
    }

    location / {
        proxy_pass http://web_service/;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto https;
    }
}
```

Reload Nginx:
```bash
docker compose exec gateway nginx -s reload
```

### 3. Automatic SSL Renewal Cron
Add a simple cron job to renew the certificate automatically:
```bash
crontab -e
# Add this line to run daily at 3 AM:
0 3 * * * docker run --rm -v playnepal_certbot_conf:/etc/letsencrypt -v playnepal_certbot_www:/var/www/certbot certbot/certbot renew --webroot -w /var/www/certbot --quiet && docker compose -f /opt/playnepal/docker-compose.yml exec gateway nginx -s reload
```

---

## 📱 Part 4: Connecting the Flutter Mobile App to Your Server

When building or running your Flutter mobile app, point it to your production VPS URL:

### Option A: Using `--dart-define` at Build Time
```bash
flutter build apk --release --dart-define=API_URL=https://yourdomain.com/api
```
*(Or if using an IP address: `flutter build apk --release --dart-define=API_URL=http://YOUR_SERVER_IP/api`)*

### Option B: Using the In-App Server Settings Button
1. Open the mobile app on your phone.
2. On the Login Screen, tap the **"Server"** badge at the bottom.
3. Enter your domain: `https://yourdomain.com/api` (or `http://YOUR_SERVER_IP/api`).
4. Tap **"Test Connection"** to verify that your phone can reach the backend.
5. Tap **"Save & Apply"**.

---

## 🛠️ Part 5: Maintenance & Operational Commands

### View Logs in Real Time
```bash
# Aggregated logs
docker compose logs -f

# Backend only
docker compose logs -f backend

# Nginx access & error logs
docker compose logs -f gateway
```

### Database Backup (Dump to SQL file)
```bash
docker compose exec db mysqldump -u root -pChangeThisSecretRootPassword_2026! playnepal_db > /opt/backups/playnepal_$(date +%F).sql
```

### Database Restore (from SQL file)
```bash
docker compose exec -T db mysql -u root -pChangeThisSecretRootPassword_2026! playnepal_db < /opt/backups/playnepal_backup.sql
```

### Restarting or Updating Application
```bash
# Pull latest git changes
git pull origin main

# Rebuild and restart only changed containers without downtime
docker compose up -d --build
```

### Stopping the Services
```bash
# Stop containers (preserves database and uploads volumes)
docker compose stop

# Stop and remove containers and network (volumes are preserved)
docker compose down

# DANGER: To remove containers AND delete all database data:
# docker compose down -v
```

---

## ☁️ Part 6: Free Cloud Launch (Vercel + Render + Aiven MySQL + Android APK)

Because PlayNepal runs a persistent Express API (`backend/`), local image uploads (`backend/uploads/`), and a MySQL database, **Vercel hosts the React Web Portal (`admin-web/`)**, while **Render** hosts `backend/` and **Aiven** (or Railway) hosts **MySQL**.

### Step 1: Create Free Cloud MySQL (Aiven)
1. Sign up at [aiven.io](https://aiven.io/) and create a **Free MySQL 8** service (database name is `defaultdb` by default).
2. Copy the connection details (**Host**, **Port**, **User**, **Password**, **Database**) or the `mysql://...` **Service URI**.

### Step 2: Deploy Backend API on Render
1. Push this repository to GitHub (`git push -u origin main`).
2. In [render.com](https://render.com/), choose **New + → Blueprint** (uses `render.yaml`), or **New + → Web Service** with:
   - **Root Directory:** `backend`
   - **Runtime:** `Docker` (uses `backend/Dockerfile`)
   - **Health Check Path:** `/health`
3. Add these **Environment Variables** in Render:
   - `NODE_ENV` = `production`
   - `PORT` = `5000`
   - `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` *(or set `DATABASE_URL` directly from Aiven)*
   - `DB_SSL` = `true`
   - `AUTO_INIT_DB` = `true` *(automatically creates all 16 tables and default seed users on first boot)*
   - `JWT_SECRET` = `<generate a strong random secret>`
   - `CORS_ORIGIN` = `*` *(after Vercel deploys, set this to your exact `https://your-app.vercel.app` URL)*
4. Deploy and copy your live backend URL (e.g., `https://playnepal-backend.onrender.com`). Verify `https://playnepal-backend.onrender.com/health` returns `{"status":"ok"}`.

### Step 3: Deploy Web Portal on Vercel
1. In [vercel.com](https://vercel.com/), click **Add New → Project** and import your GitHub repo.
2. Set **Root Directory** to `admin-web` (Framework Preset: **Vite**). `admin-web/vercel.json` is already configured for React SPA routes.
3. Add **Environment Variable**:
   - `VITE_API_URL` = `https://playnepal-backend.onrender.com/api` *(replace with your Render URL)*
4. Click **Deploy**. Your Admin & Venue Owner Portal is now live at `https://your-project.vercel.app`.

### Step 4: Build & Share the Public Android APK
Rebuild the release APK pointing directly to your Render HTTPS URL so anyone on any network can install and use the app immediately:
```powershell
flutter build apk --release --dart-define=API_URL=https://playnepal-backend.onrender.com/api
```
Share `build/app/outputs/flutter-apk/app-release.apk` via Google Drive, GitHub Releases, or WhatsApp. Users can also override the server URL anytime from the **Server** button on the Login Screen.
