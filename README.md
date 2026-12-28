# FoodSave

A full-stack application to reduce food waste by connecting merchants with unsold products to clients who can reserve them at a discounted price.

---

## Project Overview

Merchants in everyday commerce often discard unsold or near-expiry products. FoodSave provides a platform where merchants can list these products at reduced prices, and clients can browse, reserve, and collect them.

The project is built with Flutter for the frontend, PHP for the REST API, and MySQL for data storage. It currently runs locally using WAMP as the development server.

---

## Main Features

**Client**
- Register and log in with email and password
- Browse available discounted products with images, prices and stock levels
- View full product details (description, expiry date, merchant name)
- Reserve one or more units of a product with quantity selection
- Track reservations and cancel them while they are still pending
- SmartRecipe: select available products and generate an anti-waste recipe (uses Google Gemini API if a key is configured, with a built-in fallback if not)

**Merchant**
- Dashboard with quick access to all merchant tools
- Add products with name, description, original price, discounted price, quantity, expiry date, category, and optional photo
- View, edit and delete their own product listings
- Receive incoming reservations and confirm, refuse or mark them as completed

**Administrator**
- Dashboard showing live platform statistics: total users, active products, reservations count, total revenue
- View and delete any user account
- Supervise and delete any product across all merchants

---

## Technologies Used

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter 3.32.4 / Dart 3.8.1 |
| Backend | PHP 8.x |
| Database | MySQL 8.0 |
| Local server | WAMP64 |
| HTTP client | `http` ^1.6.0 |
| Image selection | `image_picker` ^1.2.1 |
| AI recipes | Google Gemini API (optional) |

---

## Project Architecture

```
┌──────────────────────────────────────┐
│          Flutter App (frontend/)     │
│  Web · Android · iOS · Windows       │
│                                      │
│  17 screens in lib/                  │
│  HTTP + multipart via http package   │
└───────────────┬──────────────────────┘
                │  JSON REST API
                │  multipart/form-data (image upload)
                ▼
┌──────────────────────────────────────┐
│       PHP REST API (backend/)        │
│  http://localhost/foodsave_api/      │
│                                      │
│  auth/        login, register        │
│  products/    CRUD + image upload    │
│  reservations/ booking management   │
│  admin/       users, stats           │
│  ai/          recipe generation      │
│  categories/  product categories     │
└───────────────┬──────────────────────┘
                │  PDO (MySQL)
                ▼
┌──────────────────────────────────────┐
│     MySQL Database (database/)       │
│     foodsave_db                      │
│                                      │
│  users · products · categories       │
│  reservations · reservation_details  │
└──────────────────────────────────────┘
```

---

## Project Structure

```
FoodSave/
│
├── frontend/                        # Flutter application
│   ├── lib/
│   │   ├── main.dart                # Entry point and route definitions
│   │   ├── globals.dart             # Base API URL and buildImageUrl() helper
│   │   ├── login_form.dart
│   │   ├── register_form.dart
│   │   ├── home_screen.dart         # Role-based home navigation
│   │   ├── list_products.dart
│   │   ├── product_detail.dart
│   │   ├── add_product_form.dart
│   │   ├── edit_product.dart
│   │   ├── reservations.dart
│   │   ├── merchant_dashboard.dart
│   │   ├── merchant_products.dart
│   │   ├── merchant_reservations.dart
│   │   ├── admin_dashboard.dart
│   │   ├── admin_users.dart
│   │   ├── admin_products.dart
│   │   └── smart_recipe.dart
│   ├── web/                         # Flutter Web entry files
│   ├── android/                     # Android platform files
│   ├── ios/                         # iOS platform files
│   ├── test/
│   ├── pubspec.yaml
│   ├── pubspec.lock
│   └── .gitignore
│
├── backend/                         # PHP REST API
│   ├── auth/
│   │   ├── login.php
│   │   └── register.php
│   ├── products/
│   │   ├── get_products.php
│   │   ├── get_product.php
│   │   ├── add_product.php          # Handles multipart image upload
│   │   ├── update_product.php
│   │   └── delete_product.php
│   ├── reservations/
│   │   ├── get_reservations.php
│   │   ├── add_reservation.php
│   │   ├── cancel_reservation.php
│   │   └── update_reservation_status.php
│   ├── admin/
│   │   ├── get_stats.php
│   │   ├── get_users.php
│   │   ├── get_all_products.php
│   │   ├── add_user.php
│   │   ├── update_user.php
│   │   ├── delete_user.php
│   │   └── delete_product.php
│   ├── ai/
│   │   └── generate_recipe.php
│   ├── categories/
│   │   ├── get_categories.php
│   │   └── add_category.php
│   ├── config/
│   │   ├── db.example.php           # Template — copy to db.php and fill in your credentials
│   │   ├── response.php             # JSON helpers and CORS headers
│   │   └── ai_config.php            # Optional Gemini API key (via environment variable)
│   ├── uploads/                     # Uploaded product images (not versioned)
│   │   ├── .gitkeep
│   │   └── .htaccess
│   └── .gitignore
│
├── database/
│   └── foodsave_db.sql              # Database schema + category seed data
│
├── README.md
└── .gitignore
```

---

## Installation and Setup

### Prerequisites

- [WAMP64](https://www.wampserver.com/) installed and running (Apache + MySQL)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.32+
- Google Chrome (for Flutter Web)

---

## Database Configuration

1. Start WAMP and open **phpMyAdmin** at `http://localhost/phpmyadmin`.
2. Create a new database:
   - Name: `foodsave_db`
   - Collation: `utf8mb4_unicode_ci`
3. Import the schema:
   - Select the `foodsave_db` database
   - Go to **Import** → choose `database/foodsave_db.sql` → click **Go**

This creates all five tables (`users`, `products`, `categories`, `reservations`, `reservation_details`) and inserts the four default product categories.

---

## Backend Configuration

1. Copy the `backend/` folder to your WAMP www directory:
   ```
   C:\wamp64\www\foodsave_api\
   ```

2. Create the database config file from the template:
   ```
   copy config\db.example.php config\db.php
   ```
   Then edit `config/db.php` with your MySQL credentials:
   ```php
   $host     = "localhost";
   $port     = "3306";
   $dbname   = "foodsave_db";
   $username = "root";
   $password = "";        // WAMP default is empty
   ```

3. Make sure the `uploads/` folder is writable by Apache.

4. Test the connection:
   ```
   http://localhost/foodsave_api/test_db.php
   ```
   Expected response: `{"success":true,"message":"Connexion a FoodSave reussie !","data":{"database":"foodsave_db"}}`

   > `test_db.php` is not included in this repository. You can create a simple script or test through the products endpoint instead: `http://localhost/foodsave_api/products/get_products.php`

### SmartRecipe — Gemini API (optional)

The SmartRecipe feature works without a Gemini key using a built-in fallback recipe. To enable AI-generated recipes, set your [Google AI Studio](https://aistudio.google.com/) key as an environment variable before starting Apache:

```
GEMINI_API_KEY=your_key_here
```

---

## Flutter Configuration

1. Navigate to the `frontend/` folder:
   ```bash
   cd frontend
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. The API base URL is defined in `lib/globals.dart`:
   ```dart
   const String baseUrl = 'http://localhost/foodsave_api/';
   ```
   If you run on a physical device, replace `localhost` with your machine's local IP address (find it with `ipconfig` on Windows).

---

## How to Run the Project

Make sure WAMP is running, then:

```bash
# Enable Flutter Web (first time only)
flutter config --enable-web

# Run on Chrome
cd frontend
flutter run -d chrome --web-port 8080

# Or run on Windows desktop
flutter run -d windows
```

The app opens at `http://localhost:8080`.

**Default test accounts** (after importing the database and running the seed script):

| Role | Email | Password |
|------|-------|----------|
| Client | `sonia@gmail.com` | `client123` |
| Merchant | `commercant@gmail.com` | `commercant123` |

> These accounts are created by `seed_database.php`, which is not included in this repository for security reasons. You can register new accounts directly from the app's registration screen, or create them manually in phpMyAdmin.

---

## Image Management

Product images are uploaded by merchants when adding a product. The flow is:

1. Merchant selects an image from their device gallery (`image_picker`)
2. Flutter sends the image as `multipart/form-data` to `backend/products/add_product.php`
3. PHP validates the file extension, generates a unique filename, and saves it in `uploads/`
4. Only the filename is stored in MySQL (`products.image` column)
5. Flutter calls `buildImageUrl()` in `globals.dart` to reconstruct the full URL and displays it with `Image.network()`

The `uploads/` folder is excluded from version control. If an image field contains a full URL (such as an Unsplash link), `buildImageUrl()` uses it directly without prepending the local path.

---

## Future Improvements

Not yet implemented:

- Product search and filter by name, category or price
- User profile editing
- Push notifications for reservation status changes
- Online payment at reservation time
- Merchant profile with shop name and logo
- Rating system for merchants

---

## Author

Developed as a final-year project — Licence DSI, 3rd year.
