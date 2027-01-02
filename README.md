# LibraryHub (`book_library_interface`)

**LibraryHub** is a cross-platform Flutter application for managing a modern book library. It serves both **library members** (browsing books, reading in-app, tracking loans, chatting with an AI librarian) and **library staff & administrators** (managing the catalog, physical copies, barcode circulation, inventory, dashboards, and user roles).

---

## Key Features

### For Members
- **Authentication & Profile:** Sign up, sign in, session persistence with secure token storage, profile editing, and automatic sign-out on expired sessions.
- **Book Catalog & Discovery:** Browse books by category, search the catalog, view availability, and inspect full book details.
- **In-App Book Reader:** Read books directly inside the app with saved reading progress, bookmarks, and preferences.
- **My Loans:** View active, returned, and overdue loans along with due dates.
- **AI Library Assistant:** Chat with an AI librarian, get personalized book recommendations, and generate AI book summaries.

### For Librarians & Staff
- **Staff Dashboard:** Overview of library statistics, popular books, charts, and recent activities.
- **Catalog & Categories Management:** Create, edit, and delete books and categories, plus search and import books directly from **Google Books**.
- **Physical Copies & Inventory:** Track individual book copies (including bulk copy creation) and inspect library-wide inventory summaries.
- **Barcode Scanner & Circulation:** Scan book copy barcodes using the device camera to process **Borrow** and **Return** workflows quickly.
- **All Loans Monitoring:** View all member loans and filter overdue items.

### For Administrators
- **Users, Roles & Permissions:** Manage user accounts, assign roles (`member`, `librarian`, `admin`), and inspect/configure permissions.

### App Experience
- **Role-Based Navigation:** Routes and actions adapt automatically based on the logged-in user's role.
- **Light & Dark Theme:** Material 3 design using **Plus Jakarta Sans** typography with persistent light/dark theme switching.
- **Configurable API Server:** Switch between the hosted backend and a local development server without rebuilding.

---

## User Roles & Access

| Role | Access Overview |
| :--- | :--- |
| **Member** | Browse catalog, read books, manage bookmarks/reading progress, view own loans, use AI assistant, edit own profile. |
| **Librarian (Staff)** | All Member features + Staff Dashboard, add/edit books & categories, Google Books import, manage book copies & inventory, barcode borrow/return scanner, view all loans & overdue loans. |
| **Admin** | All Librarian features + Users management and Roles & Permissions management. |

---

## Tech Stack

| Category | Package / Technology |
| :--- | :--- |
| **Framework** | Flutter (Dart SDK `^3.14.2`, Material 3 via `material_ui`) |
| **State Management** | `flutter_riverpod` |
| **Routing** | `go_router` |
| **Networking** | `dio` (with auth token interceptor & unified `ApiException` handling) |
| **Secure Storage** | `flutter_secure_storage` (auth token, user role, preferences, bookmarks) |
| **Barcode Scanning** | `mobile_scanner` |
| **Web / Reader View** | `webview_flutter` |
| **Typography** | `google_fonts` (`Plus Jakarta Sans`) |

---

## Project Structure

```text
lib/
├── main.dart                         # App entry point, ProviderScope, theme & router setup
├── core/
│   ├── api/                          # DioClient, AuthInterceptor, ApiException
│   ├── constants/                    # ApiConstants (base URL, endpoints, storage keys)
│   ├── models/                       # Shared models (UserModel, UserRole)
│   ├── router/                       # GoRouter routes and RoleGuard
│   ├── storage/                      # TokenStorage & LibraryPreferencesStorage
│   └── theme/                        # AppColors, AppTheme (light/dark), ThemeProvider
├── features/
│   ├── ai_assistant/                 # AI chat, recommendations, and summaries
│   ├── auth/                         # Auth UI components (header, hero banner, cards)
│   ├── catalog/                      # Book catalog, details, forms, categories, reader, Google Books import
│   ├── controllers/                  # Login, Register, and Profile controllers
│   ├── copies/                       # Physical book copy management
│   ├── dashboard/                    # Staff dashboard stats, popular books, charts
│   ├── inventory/                    # Library inventory overview
│   ├── loans/                        # Staff view of all & overdue loans
│   ├── my_loans/                     # Member's personal loans
│   ├── profile/                      # Edit profile screen
│   ├── scanner/                      # Barcode scanner & borrow/return sheets
│   └── users_roles/                  # Admin user, role, and permission management
├── screens/                          # Top-level screens (Splash, Login, Register, Home, Settings)
└── shared/widgets/                   # Reusable UI widgets (buttons, badges, shimmer, logo, server URL dialog)

test/
├── widget_test.dart                  # Core widget & responsive light/dark screen tests
├── ai_assistant_test.dart            # AI assistant feature tests
├── copies_scanner_test.dart          # Book copies & barcode scanner workflow tests
└── loans_inventory_test.dart         # Loans & inventory screen tests
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Dart `^3.14.2`)
- Android Studio / Xcode (for Android Emulator, iOS Simulator, or physical devices)

### Installation & Run

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd book_library_interface
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the app:**
   ```bash
   flutter run
   ```

---

## Backend & API Configuration

By default, the app connects to the hosted REST API configured in `lib/core/constants/api_constants.dart`:

```text
https://booklibraryapp-y3-s1.onrender.com/api/v1
```

### Connecting to a Local Backend (e.g. Laravel on Port 8000)

You can override the API URL in two ways:

1. **At run/build time with `--dart-define`:**
   - **Android Emulator:**
     ```bash
     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
     ```
   - **iOS Simulator / macOS:**
     ```bash
     flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
     ```
   - **Physical device on the same Wi-Fi:**
     ```bash
     flutter run --dart-define=API_BASE_URL=http://<YOUR_LOCAL_IP>:8000/api/v1
     ```

2. **Directly inside the app (no rebuild needed):**
   - **Long-press** the **LibraryHub** logo on the Login or Register screen, or open **Settings** to configure the API server URL.

### Expected Backend API Modules (`/api/v1`)
- **Auth:** `/login`, `/register`, `/logout`, `/me`
- **Catalog:** `/books`, `/books/{id}`, `/books/{id}/inventory`, `/categories`
- **Copies & Inventory:** `/book-copies`, `/book-copies/bulk`, `/book-copies/barcode/{barcode}`, `/inventory`, `/inventory/summary`
- **Circulation & Loans:** `/borrow`, `/loans`, `/loans/overdue`, `/loans/my-loans`, `/loans/{id}/return`
- **Google Books:** `/google-books/search`, `/google-books/{id}`, `/google-books/import`
- **AI Assistant:** `/ai/chat`, `/ai/recommendations`, `/ai/summarize/{id}`
- **Dashboard:** `/dashboard/stats`, `/dashboard/popular-books`, `/dashboard/recent-activities`, `/dashboard/charts`
- **Admin:** `/users`, `/roles`, `/permissions`

---

## Testing & Code Quality

Run static analysis:
```bash
flutter analyze
```

Run the test suite:
```bash
flutter test
```
