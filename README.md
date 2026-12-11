![BinGo poster](poster.png)

# BinGo

**Scan a recycling bin, log what you dropped, earn points, and spend them at local shops.** BinGo helps city residents and students turn everyday recycling into rewards, streaks and friendly competition between neighbourhoods and schools.

![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.10-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20·%20Firestore%20·%20Storage-FFCA28?logo=firebase&logoColor=black)
![Provider](https://img.shields.io/badge/State-Provider-4CAF50)
![Android](https://img.shields.io/badge/Android-APK-3DDC84?logo=android&logoColor=white)

[Demo](#demo) · [Download](#download) · [Features](#features) · [Screenshots](#screenshots) · [How it is built](#how-it-is-built) · [Run it yourself](#run-it-yourself)

## Demo

[![Watch the demo](https://img.youtube.com/vi/VIDEO_ID/maxresdefault.jpg)](https://www.youtube.com/watch?v=VIDEO_ID)

One full journey: sign up with a phone number → scan a bin → log 3 plastic bottles → see the points, streak and chest → find bins on the map → climb the weekly ranks → spend points on a free coffee.

## Download

<a href="https://github.com/Emery-Abayo/BinGo_app/releases/latest"><img src="https://img.shields.io/badge/Download-APK%20v1.0.0-163F2C?style=for-the-badge&logo=android&logoColor=white" alt="Download the APK"></a>

<img src="download-qr.png" width="140" alt="QR code to the download page">

Scan the QR code with your phone, download `BinGo.apk`, open it and allow "Install unknown apps". Android 6.0 or newer.

**Note:** the released APK is a demo build with sample data. Any 6-digit code signs you in, and you can type bin number 42, 7 or 21 instead of scanning.

## Features

**Recycling**
- Scan the QR code on a bin with the camera (or type the bin number)
- GPS check that you're really at the bin (within 80 m)
- Log 1–5 items per drop, add an optional photo for bonus points

**Points and progress**
- Points per item: plastic 5, paper 4, glass 6
- Daily streaks with a +5 bonus, a weekly chest (+25 after 5 drops), and levels
- A city-wide monthly goal everyone contributes to

**Community**
- Weekly ranks for people, neighbourhoods and schools, reset every Monday
- Map of all bins with filters by material, how full each bin is, and directions
- Report a full bin and earn points when the team confirms it

**Rewards**
- Spend points at local partners (coffee, bus rides, groceries, meals)
- Each reward gives a unique code and QR to show at the counter

**Account**
- Sign up and log in with your phone number (SMS code) or Google
- Pick your neighbourhood and school so your points count for them

## Screenshots

| Welcome | Home | Scan a bin | Points earned |
|:-:|:-:|:-:|:-:|
| <img src="screenshots/onboarding.png" width="200"> | <img src="screenshots/home.png" width="200"> | <img src="screenshots/scan.png" width="200"> | <img src="screenshots/success.png" width="200"> |

| Bin map | Weekly ranks | Rewards |
|:-:|:-:|:-:|
| <img src="screenshots/map.png" width="200"> | <img src="screenshots/ranks.png" width="200"> | <img src="screenshots/rewards.png" width="200"> |

## How it is built

| Layer | Tools |
|---|---|
| App | Flutter 3.38, Dart 3.10, Material 3, Inter font |
| State management | Provider (`ChangeNotifier`): `AppState` holds the signed-in user and their live profile |
| Sign-in | Firebase Authentication: phone number (SMS) and Google |
| Database | Cloud Firestore, protected by security rules (`firestore.rules`) |
| Photos | Firebase Storage (optional) |
| Phone features | `mobile_scanner` (QR), `geolocator` (GPS), `image_picker` (camera), `url_launcher` (directions) |
| Map | `flutter_map` with OpenStreetMap / CARTO tiles |
| Rewards | `qr_flutter` for reward codes |
| Build | GitHub Actions builds the APK and publishes the Release |

**Data in Firestore:** `users` (profile, points, streak), `bins`, `drops` (each logged drop), `groups` (neighbourhoods and schools with weekly points), `rewards`, `redemptions` (reward codes), `reports` (full-bin reports), `goals/current` (the city goal).

**Fair play:** every point change is written in one Firestore transaction, and the security rules only allow points to go up by exactly what a recorded drop is worth, or down by exactly a reward's cost.

### Folder structure

```
lib/
├── main.dart                  Starts Firebase (or demo mode) and picks the first screen
├── core/                      Pure Dart, no Flutter widgets
│   ├── game.dart              Points rules, streaks, levels, weeks, models
│   ├── seed_data.dart         Starter bins, rewards, neighbourhoods (demo mode)
│   └── theme.dart             Colours and text styles
├── data/                      Talking to the backend
│   ├── backend.dart           The interface the screens use
│   ├── firebase_backend.dart  Firebase Auth + Firestore + Storage
│   └── demo_backend.dart      Same interface with sample data, no setup needed
├── state/
│   └── app_state.dart         Provider state: auth user + live profile
├── screens/                   One file per screen
│   ├── onboarding_screen.dart, profile_setup_screen.dart, shell.dart (tabs)
│   ├── home_screen.dart, scan_screen.dart, success_screen.dart
│   └── map_screen.dart, ranks_screen.dart, rewards_screen.dart
└── widgets/
    └── common.dart            Buttons, pills, cards, logo, avatars
test/game_test.dart            Unit tests for the points rules
firestore.rules                Database security rules
tool/seed/                     Loads starter data into Firestore and makes bin QR stickers
.github/workflows/             APK build + Release, screenshots
```

## Run it yourself

**What you need:** Flutter 3.38 (`flutter --version`), Android Studio or an Android phone with USB debugging, and Node 20+ for the seed tool.

```bash
git clone https://github.com/Emery-Abayo/BinGo_app.git
cd BinGo_app
flutter pub get
flutter run
```

Without Firebase set up, the app opens in **demo mode** (yellow "DEMO MODE" tag): sample data, any 6-digit code signs you in. To connect the real backend:

1. **Create a Firebase project** at <https://console.firebase.google.com>. Enable **Authentication → Phone** and **Google**, and create a **Firestore database**.
2. **Add an Android app** with package name `app.bingo.recycle`. Add your signing key's SHA-1 and SHA-256 fingerprints (`keytool -list -v -keystore your.jks`), download `google-services.json` and put it in `android/app/`.
3. **Deploy the rules and indexes:**
   ```bash
   npm install -g firebase-tools
   firebase login && firebase use --add
   firebase deploy --only firestore
   ```
4. **Load the starter data** (bins, neighbourhoods, schools, rewards, city goal) with a service-account key from *Project settings → Service accounts*:
   ```bash
   cd tool/seed && npm install
   node seed.mjs /path/to/service-account.json
   ```
   This also writes a printable QR sticker for every bin into `tool/seed/bin-qr-codes/`.
5. **Build the APK:** `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`

**Signing (optional locally, used by GitHub Actions):** create `android/key.properties` with `storeFile=../keys/bingo.jks`, `storePassword`, `keyAlias`, `keyPassword`. On GitHub, add the secrets `GOOGLE_SERVICES_JSON`, `BINGO_KEYSTORE_BASE64` and `BINGO_KEYSTORE_PASSWORD`; pushing a tag like `v1.0.0` builds the APK and publishes the Release. No keys or passwords are stored in this repository.

## Author

**STUDENT_FULL_NAME** · Student ID: **STUDENT_ID**
Mobile Programming, AUCA Innovation Center · Capstone 2026
