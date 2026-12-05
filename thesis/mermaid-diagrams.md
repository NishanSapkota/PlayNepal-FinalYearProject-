# Mermaid sources for PlayNepal thesis figures

Export each block from mermaid.live as PNG/SVG if you prefer cleaner line art than the generated images.

## Figure 1 — System context

```mermaid
flowchart LR
  P[Player<br/>Flutter app]
  VO[Venue Owner<br/>React portal]
  A[Administrator<br/>React portal]
  E[eSewa ePay v2]
  S[PlayNepal<br/>Nginx + Express + MySQL]

  P -->|JWT, matches, chat, bookings| S
  VO -->|venues, courts, slots, tournaments| S
  A -->|KPIs, roles, owner status| S
  S -->|signed checkout HTML| E
  E -->|success / failure redirect| S
```

## Figure 3 — Docker topology

```mermaid
flowchart TB
  C[Flutter APK / Browser]
  G[playnepal-gateway<br/>Nginx :80]
  B[playnepal-backend<br/>Express :5000]
  W[playnepal-web<br/>Nginx SPA :80]
  D[(playnepal-db<br/>MySQL 8.0 :3306)]

  C --> G
  G -->|/api /uploads /app.apk| B
  G -->|/ | W
  B --> D
```

## Figure 5 — DFD Level 0

```mermaid
flowchart LR
  P((Player))
  VO((Venue Owner))
  A((Admin))
  E((eSewa))
  SYS((PlayNepal System))

  P <-->|auth, match, chat, book, pay| SYS
  VO <-->|venues, slots, bookings, tournaments| SYS
  A <-->|stats, roles, governance| SYS
  E <-->|HMAC checkout + callback| SYS
```

## Figure 7 — Use cases (simplified)

```mermaid
flowchart TB
  subgraph PlayNepal
    UC1[Register / Login]
    UC2[Host / join match]
    UC3[Squad group chat]
    UC4[Book court + eSewa]
    UC5[Register for tournament]
    UC6[Manage venues and courts]
    UC7[Generate slots]
    UC8[Confirm tournament teams]
    UC9[Platform KPIs and RBAC]
  end
  Player --> UC1
  Player --> UC2
  Player --> UC3
  Player --> UC4
  Player --> UC5
  Owner --> UC1
  Owner --> UC6
  Owner --> UC7
  Owner --> UC8
  Admin --> UC1
  Admin --> UC9
  Admin --> UC8
```

## Figure 9 — Join + chat (sequence)

```mermaid
sequenceDiagram
  participant H as Host
  participant API as Express API
  participant DB as MySQL
  participant J as Joining player

  H->>API: POST /api/activities
  API->>DB: insert activity
  J->>API: POST /api/activities/:id/join
  API->>DB: activity_requests + notification
  H->>API: PUT accept request
  API->>DB: ensureGroupAndAddMember + system message
  loop every 3 seconds
    H->>API: GET messages?afterId=
    J->>API: GET messages?afterId=
  end
  H->>API: POST message
  J->>API: POST message
```

## Figure 10 — Booking + eSewa (sequence)

```mermaid
sequenceDiagram
  participant P as Player WebView
  participant API as Express
  participant DB as MySQL
  participant ES as eSewa Sandbox

  P->>API: POST /initiate-esewa
  API->>P: transactionId
  P->>API: GET /esewa-checkout/:txnId
  API->>ES: signed HTML POST (HMAC-SHA256)
  ES->>API: GET /esewa-success?data=
  P->>API: POST /api/bookings
  API->>DB: transaction: lock slot, booking, payment, notify
  P->>P: PaymentReceiptDialog
```

## Figure 11 — ER (core)

```mermaid
erDiagram
  USERS ||--o{ ACTIVITIES : creates
  ACTIVITIES ||--o{ ACTIVITY_REQUESTS : has
  USERS ||--o{ ACTIVITY_REQUESTS : sends
  ACTIVITIES ||--|| CHAT_GROUPS : room
  CHAT_GROUPS ||--o{ CHAT_GROUP_MEMBERS : includes
  CHAT_GROUPS ||--o{ CHAT_MESSAGES : contains
  VENUE_OWNERS ||--o{ VENUES : owns
  VENUES ||--o{ COURTS : contains
  COURTS ||--o{ TIME_SLOTS : offers
  TIME_SLOTS ||--o| BOOKINGS : reserved_by
  USERS ||--o{ BOOKINGS : makes
  USERS ||--o{ PAYMENTS : pays
  TOURNAMENTS ||--o{ TOURNAMENT_REGISTRATIONS : receives
  USERS ||--o{ TOURNAMENT_REGISTRATIONS : enters
```
