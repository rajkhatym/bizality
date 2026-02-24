# Bizality - Business Management System

Complete business management application built with Flutter.

## Features

✅ **Login System**
- Role-based authentication
- Secure credential handling

✅ **Point of Sale (POS)**
- Product browsing with grid view
- Shopping cart functionality
- Add/remove items
- Quantity controls
- Real-time total calculation
- Checkout flow

✅ **Inventory Management**
- View all products
- Low stock alerts
- Out of stock tracking
- Update stock quantities
- Set minimum stock thresholds
- Color-coded stock status

✅ **Deliveries Tracking**
- 4 status tabs (Pending/Accepted/Delivered/Failed)
- Accept deliveries
- Mark as delivered
- Customer details view
- Delivery history

✅ **Reports & Analytics**
- Daily sales summary
- Weekly sales summary
- Monthly sales summary
- Quick stats dashboard
- Formatted revenue displays

## Installation

### Option 1: Download APK (Easiest)

1. Go to [Releases](../../releases)
2. Download latest `app-release.apk`
3. Install on Android device
4. Open app and login

### Option 2: Build from Source

**Prerequisites:**
- Flutter SDK 3.24.0+
- Android Studio (for Android builds)
- Xcode (for iOS builds, macOS only)

**Steps:**
```bash
# Clone repository
git clone <repo-url>
cd bizality_v2

# Install dependencies
flutter pub get

# Run on device/emulator
flutter run

# Build APK
flutter build apk --release
```

## Test Credentials

**Owner Account:**
- Phone: `0712345678`
- Password: `password123`

## Auto-Build

This project uses GitHub Actions for automatic APK building.

Every push to `main`/`master` branch triggers:
1. Code analysis
2. APK build
3. Automatic release creation

Find built APKs in the [Releases](../../releases) section.

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── features/
│   ├── sales/               # POS system
│   │   ├── models/          # Product, CartItem
│   │   ├── providers/       # State management
│   │   └── pages/           # POS UI
│   ├── inventory/           # Stock management
│   │   ├── models/          # StockProduct
│   │   ├── providers/       # Inventory state
│   │   └── pages/           # Inventory UI
│   ├── deliveries/          # Delivery tracking
│   │   ├── models/          # Delivery
│   │   ├── providers/       # Deliveries state
│   │   └── pages/           # Deliveries UI
│   └── reports/             # Analytics
│       ├── models/          # SalesSummary
│       ├── providers/       # Reports data
│       └── pages/           # Reports UI
```

## Technologies

- **Framework:** Flutter 3.24.0
- **State Management:** Riverpod 2.6.1
- **Navigation:** Go Router 14.6.2
- **Language:** Dart 3.5.0

## Development

### Run tests
```bash
flutter test
```

### Analyze code
```bash
flutter analyze
```

### Format code
```bash
flutter format lib/
```

## Future Features (Roadmap)

- [ ] Firebase integration
- [ ] Credit system
- [ ] Cash reconciliation
- [ ] QR code labels
- [ ] Customer management
- [ ] Multi-user support
- [ ] Data export (PDF/Excel)
- [ ] Dark mode

## License

MIT License - Free to use and modify

## Support

For issues or questions, create an issue in the repository.

---

Built with ❤️ using Flutter
