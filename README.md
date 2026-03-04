# RxLine

A comprehensive pharmacy point-of-sale (POS) system built with Flutter. RxLine provides complete pharmacy management — from sales and inventory tracking to restocking, returns, and customer management — all in a single offline-first application.

## Features

### Licensing & Activation
- RSA-SHA256 digitally signed license files verified with a bundled public key
- Device-bound licensing (tied to Android device ID)
- Tiered expiry warnings: active → info → notice → warning → critical → expired
- Install, replace, or remove license via file picker
- Color-coded license warning banner in the app header

### Authentication & Authorization
- Username/password login with BCrypt password hashing
- 8 granular permissions: POS, Products, Categories, Restock, Returns, Transactions, Users, Settings
- Permission-based navigation — users only see screens they're authorized for
- Login/logout status tracking with timestamps
- Default admin account with all permissions

### Point of Sale (POS)
- Paginated, searchable product grid with category filtering
- Visual stock indicators: green (normal), amber (low), red (out of stock), "EXPIRED" badge
- Cart management: add/remove items, increment/decrement quantities, inline discount
- Hold orders (open tabs): save a cart with a reference name, load or delete later
- Payment dialog with Cash/Card toggle, on-screen numeric keypad, and live change calculation
- Responsive layout: split panel on wide screens, FAB + bottom sheet on phones
- Stock enforcement: prevents selling expired or out-of-stock items

### Receipt System
- On-screen receipt with store header, itemized list, totals, payment info, and footer
- PDF thermal receipt printing (80mm format) via system print dialog

### Inventory Management
- Full CRUD for products: name, barcode, category, price, quantity, min stock alert, expiration date, stock tracking toggle
- Non-admin restriction: regular users cannot edit product price or quantity
- Expiration date tracking with expired product flagging
- Per-product stock check toggle (enable/disable stock enforcement)

### Category Management
- Add, edit, and delete product categories

### Transaction Management
- Summary dashboard cards: total sales, order count, cash total, card total
- Date range filtering and status filtering (All / Paid / Hold)
- View receipt for any past transaction
- CSV export with period summary (totals, order counts, payment breakdowns)

### Restock Management
- Product autocomplete search to select items
- Log supplier, cost, and quantity
- Automatically increments product inventory on restock

### Returns Management
- Product autocomplete search
- Color-coded reason chips: Expired, Damaged, Defective, Wrong Product, Customer Return, Other
- Automatically increments product quantity back into inventory on return

### Customer Management
- Full CRUD: name, phone, email, address
- Search by name, phone, or email

### User Management
- Add, edit, and delete users with 8 permission checkboxes
- BCrypt-hashed passwords; optional password change on edit
- Admin user cannot be deleted
- Status display: "Admin" badge vs "User"

### Settings
- Store info: logo (image picker), name, address lines, contact
- Tax & currency: VAT number, currency symbol, tax percentage, charge tax toggle
- Receipt footer: custom message
- Responsive two-column layout on wide screens

### Backup & Restore
- Selective backup to JSON: choose from Products, Categories, Transactions, Restocks, Returns
- Selective restore from JSON backup with auto-detection of available sections
- Metadata included: app name, version, date
- Atomic restore using database transactions

### Notification System
- Automatic hourly checks for expired and expiring-soon products (within 30 days)
- Bell icon in header with unread badge (caps at 99+)
- Animated icon when alerts exist
- Bottom sheet panel with categorized alerts

### Theming
- Light/Dark mode toggle, persisted across sessions
- Custom Material 3 design with pharmacy-branded color palette

### Responsive Design
- Phone: BottomNavigationBar with overflow "More" menu
- Tablet: NavigationRail sidebar
- All orientations supported (portrait + landscape)

### Database
- Local SQLite database with ~2,400+ pre-seeded pharmaceutical products across 20+ categories
- Indexed for fast search (product name, category, barcode)
- Schema migrations with versioned upgrades

## Tech Stack

- **Framework:** Flutter
- **State Management:** Provider
- **Database:** SQLite (sqflite)
- **Authentication:** BCrypt
- **PDF/Printing:** pdf + printing packages
- **Barcode:** barcode_widget + mobile_scanner
- **License Verification:** PointyCastle (RSA-SHA256)

## Getting Started

### Prerequisites
- Flutter SDK ^3.10.7
- Android SDK for Android builds

### Installation

```bash
git clone https://github.com/naongatjxe/RxLine.git
cd RxLine
flutter pub get
flutter run
```

### Default Login
- **Username:** admin
- **Password:** admin
