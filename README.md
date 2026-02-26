# Panic Button – Minimal Cross-Platform MVP

Cross-platform mobile app (Android + iOS) that uses a **long-press SOS button (3 seconds)** to get your location and open your chosen messaging app with a prefilled emergency message and Google Maps link. All data is stored locally; no cloud or backend.

## Features

- **3-second hold** – Reduces accidental triggers; clear progress feedback
- **Location** – Fetched only when you trigger SOS; Google Maps link in message
- **Deep links** – Opens SMS, WhatsApp, Telegram, or Email with prefilled text (you press Send)
- **Local storage** – Phone, Telegram, email, message template, preferred app stored on device only
- **Store compliant** – No automatic sending, no background SMS, no silent tracking

## Setup

1. **Flutter SDK**  
   Install [Flutter](https://docs.flutter.dev/get-started/install) and ensure `flutter` is on your PATH.

2. **Generate platform files (recommended)**  
   From the project root run:
   ```bash
   flutter create .
   ```
   This adds/updates Android and iOS project files and default launcher icons. If you already have a full project, you can skip this.

3. **Dependencies**
   ```bash
   flutter pub get
   ```

4. **Run**
   ```bash
   flutter run
   ```

## Project structure

```
lib/
├── main.dart
├── core/services/
│   ├── location_service.dart   # Permission, GPS, Google Maps link
│   ├── launcher_service.dart   # Deep links (SMS, WhatsApp, Telegram, Email)
│   └── storage_service.dart    # shared_preferences, local only
├── features/
│   ├── home/
│   │   ├── home_screen.dart
│   │   └── sos_button.dart
│   └── settings/
│       ├── settings_screen.dart
│       └── settings_form.dart
└── models/
    └── emergency_contact.dart
```

## Configuration

- **Android** – `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` in `android/app/src/main/AndroidManifest.xml`.
- **iOS** – `NSLocationWhenInUseUsageDescription` in `ios/Runner/Info.plist` (already set).

## Usage

1. Open **Settings** (top-right), enter phone/Telegram/email, default message, and choose communication method. Save.
2. On the home screen, **hold the red SOS button for 3 seconds**.
3. The app gets your location, builds the message with a Google Maps link, and opens the selected app. You tap **Send** yourself.

No automatic sending, no background SMS, no silent tracking – suitable for App Store and Play Store policies.
