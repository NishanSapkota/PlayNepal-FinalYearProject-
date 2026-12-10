# PlayNepal — Sports Matchmaking, Tournament Discovery & Venue Booking Platform

PlayNepal is a multi-platform sports coordination ecosystem built for Nepal. It connects recreational athletes with nearby matches, squad group chats, hourly court bookings, and tournament registrations with eSewa Web Portal payment support.

---

## 🧩 Artefact Components

| Component | Stack | Purpose | Location |
| :--- | :--- | :--- | :--- |
| **1. Mobile Application** | Flutter `3.35.2` / Dart `3.9.0` | Player app for matchmaking, squad chat, venue booking, tournaments, eSewa checkout, receipts & alerts | [`lib/`](./lib) |
| **2. Web Portal** | React `19.3.1` / Vite `8.3.5` | Responsive dashboard for **Venue Owners** and **Platform Administrators** | [`admin-web/`](./admin-web) |
| **3. Backend REST API** | Node.js / Express `5.2.1` | Unified API, JWT auth, RBAC, Multer image uploads, eSewa ePay v2 bridge, APK hosting | [`backend/`](./backend) |
| **4. Relational Database** | MySQL `8.0` (`playnepal_db`) | 16-table schema storing users, admins, owners, venues, courts, slots, bookings, payments, chats & alerts | [`docker/mysql/init.sql`](./docker/mysql/init.sql) |
| **5. Deployment Stack** | Docker Compose + Nginx `1.27` | Reverse proxy gateway routing `/` to Web Portal and `/api/` to Express backend | [`docker-compose.yml`](./docker-compose.yml) |

---

## ✨ Key Implemented Features

### Player Mobile App (`Flutter`)
- **Authentication & Profile:** Player registration/login (email or Nepal mobile number), profile editing, and dynamic server connection switcher on login.
- **Sports Matchmaking:** Create match activities across 7 sports (`Futsal`, `Cricket`, `Basketball`, `Football`, `Volleyball`, `Trekking/Hiking`, `Other`), filter by sport, and send/manage join requests.
- **Match Squad Group Chat:** Accepting a player's join request automatically creates/updates a match squad group chat with system join announcements and live polling.
- **Venue Discovery & Slot Booking:** Search venues, filter by sport, inspect courts/rates, view real-time hourly slot availability, and book with eSewa checkout.
- **Tournament Discovery & Registration:** Browse tournaments, register teams, and pay entry fees to the organizer's designated eSewa ID.
- **eSewa Web Portal & Digital Receipts:** In-app WebView checkout (`rc-epay.esewa.com.np` UAT sandbox) + offline demo fallback + itemized digital receipts.
- **My Bookings & In-App Alerts:** Dual-tab booking/registration tracker and notification center for match approvals, team confirmations, and alerts.

### Venue Owner & Admin Web Portal (`React`)
- **Venue Owner Hub:** Register venues with photo uploads, add courts, generate daily hourly slots, track live bookings with eSewa transaction IDs, host tournaments (with recipient eSewa phone), and approve/decline team entries.
- **Admin Control Panel:** Platform KPI overview, user role governance, venue owner activation/suspension, and system-wide tournament monitoring.
- **Mobile-Responsive UI:** Adaptive layout across desktop, tablet, and mobile browsers.

---

## 🚀 Quick Start (Recommended: Docker Compose)

Requires **Docker Desktop** (or Docker Engine + Compose on Linux).

```bash
# 1. Copy environment variables template
cp .env.example .env

# 2. Build and start all 4 services (MySQL, Express API, React Web, Nginx Gateway)
docker compose up -d --build

# 3. Verify all containers are healthy
docker compose ps
```

Once running:
- **Web Portal (Admin & Venue Owner):** [http://localhost](http://localhost)
- **Backend REST API:** [http://localhost/api/activities](http://localhost/api/activities)
- **Android APK Download (LAN/Mobile):** `http://<YOUR_HOST_IP>/app.apk`

---

## 🛠️ Manual Local Setup (Without Docker)

### 1. Database Setup
Import [`docker/mysql/init.sql`](./docker/mysql/init.sql) into MySQL 8.0 to create `playnepal_db` with all 16 tables and seed data.

### 2. Backend API
```bash
cd backend
npm install
# Configure backend/.env (PORT, DB_HOST, DB_USER, DB_PASSWORD, DB_NAME, JWT_SECRET)
npm run dev
```

### 3. Web Portal
```bash
cd admin-web
npm install
npm run dev
```
Open [http://localhost:5173](http://localhost:5173).

### 4. Flutter Mobile App
```bash
flutter pub get
flutter run
```
> **Physical Phone Tip:** On the app Login screen, tap the **Server** chip at the bottom to enter your laptop's Wi-Fi IP (`http://<WIFI_IP>/api` for Docker or `http://<WIFI_IP>:5000/api` for local Node) and tap **Test Connection**.

---

## 🔑 Seeded Demo Accounts

| Role | Interface | Email | Password |
| :--- | :--- | :--- | :--- |
| **Player** | Flutter Mobile App | `demo@playnepal.com` | `PlayNepal1` |
| **Venue Owner** | Web Portal (Venue Owner tab) | `owner@playnepal.com` | `PlayNepalOwner1` |
| **Super Admin** | Web Portal (Admin Portal tab) | `admin@playnepal.com` | `PlayNepalAdmin1` |

*For eSewa Sandbox WebView testing, use eSewa UAT test credentials displayed on the checkout banner (`9806800001` / MPIN `1122` / OTP `123456`).*

---

## 🧪 Testing & Verification

```bash
# Run Flutter widget & unit tests (17 tests across 6 test files)
flutter test

# Lint React Web Portal
npm --prefix admin-web run lint

# Production build check for Web Portal
npm --prefix admin-web run build
```

See [`DEPLOY.md`](./DEPLOY.md) for Linux VPS hosting and Let's Encrypt HTTPS deployment instructions.
