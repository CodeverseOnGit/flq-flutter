# 📖 Family Legacy Quest — Flutter Mobile App

A warm, emotional family storytelling app for iOS and Android. Preserves memories, shares stories, completes challenges, and builds a living family timeline.

Uses the **same Supabase backend** as the web version — same schema, same data, same families.

---

## ✨ Features

- 📖 Story feed with cover images, tags, reactions, comments
- 📅 Animated split chronological timeline
- 🏆 Quest system with points
- 👨‍👩‍👧‍👦 Family spaces with 6-character invite codes
- 🔔 Real-time notifications via Supabase Realtime
- 🏅 Badge progression system
- 👤 Profile with avatar upload
- 🔍 Debounced story search
- 250 built-in story prompts

---

## 🛠 Tech Stack

- **Flutter 3.x** (Dart)
- **Supabase Flutter** — auth, database, storage, realtime
- **Provider** — state management
- **GoRouter** — navigation
- **CachedNetworkImage** — image loading
- **ImagePicker** — photo uploads
- **flutter_animate** — animations

---

# 🚀 Complete Setup Guide

## Prerequisites

Install these before starting:

### 1. Install Flutter

**macOS:**
```bash
# Using Homebrew
brew install --cask flutter

# Or download from flutter.dev
# https://docs.flutter.dev/get-started/install/macos
```

**Windows:**
```
Download from: https://docs.flutter.dev/get-started/install/windows
Extract to C:\flutter
Add C:\flutter\bin to your PATH environment variable
```

**Linux:**
```bash
sudo snap install flutter --classic
```

Verify installation:
```bash
flutter --version
flutter doctor
```

`flutter doctor` will tell you exactly what else needs installing. Fix everything it flags.

---

### 2. Install an IDE

**Option A — VS Code (recommended):**
1. Download from https://code.visualstudio.com
2. Install extensions:
   - **Flutter** (by Dart Code)
   - **Dart** (by Dart Code)

**Option B — Android Studio:**
1. Download from https://developer.android.com/studio
2. Install plugins: **Flutter** and **Dart**

---

### 3. Set Up Android Development

1. Install **Android Studio** (even if using VS Code for editing)
2. Open Android Studio → **More Actions** → **SDK Manager**
3. Under **SDK Platforms**, install **Android 14 (API 34)** or latest
4. Under **SDK Tools**, install:
   - Android SDK Build-Tools
   - Android Emulator
   - Android SDK Platform-Tools
5. Create a virtual device: **More Actions** → **Virtual Device Manager** → **Create Device**
6. Choose any Pixel device → latest system image → Finish

Accept licenses:
```bash
flutter doctor --android-licenses
```

---

### 4. Set Up iOS Development (macOS only)

1. Install **Xcode** from the Mac App Store
2. Open Xcode once to accept the license agreement
3. Install command line tools:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   ```
4. Install CocoaPods:
   ```bash
   sudo gem install cocoapods
   ```

---

## Project Setup

### Step 1 — Add Your Supabase Credentials

Open `lib/utils/constants.dart` and replace the placeholder values:

```dart
static const supabaseUrl = 'https://YOUR_PROJECT_ID.supabase.co';
static const supabaseAnonKey = 'YOUR_ANON_KEY_HERE';
```

Get these from: **Supabase Dashboard** → **Project Settings** → **API**

> ⚠️ If you haven't set up Supabase yet, follow the full schema setup in the web app's README first. The Flutter app uses the exact same database.

---

### Step 2 — Install Dependencies

```bash
cd family-legacy-quest-flutter
flutter pub get
```

For iOS, also install CocoaPods dependencies:
```bash
cd ios
pod install
cd ..
```

---

### Step 3 — Run the App

**On Android emulator or device:**
```bash
# List available devices
flutter devices

# Run on a specific device
flutter run -d emulator-5554

# Or just run (picks the only connected device)
flutter run
```

**On iOS simulator (macOS only):**
```bash
# Open simulator first
open -a Simulator

# Then run
flutter run -d iPhone
```

**On a physical device:**
- Android: Enable **Developer Options** → **USB Debugging** on your phone, plug in via USB
- iOS: Trust your Mac on the device when prompted, then `flutter run`

---

### Step 4 — Hot Reload

While running, press:
- `r` — hot reload (instant UI updates)
- `R` — hot restart (full restart)
- `q` — quit

---

## 🏗 Build for Release

### Android APK (for direct install / testing)

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

Send this file to Android devices and install it directly.

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### iOS IPA (for App Store / TestFlight)

```bash
flutter build ipa --release
```

Then open Xcode to archive and upload:
```bash
open ios/Runner.xcworkspace
```

Product → Archive → Distribute App

---

## 📱 Deploy to App Stores

### Google Play Store

**1. Create a keystore (do this once, keep it safe):**
```bash
keytool -genkey -v -keystore ~/my-release-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias my-key-alias
```

**2. Create `android/key.properties`:**
```properties
storePassword=your_keystore_password
keyPassword=your_key_password
keyAlias=my-key-alias
storeFile=/Users/yourname/my-release-key.jks
```

**3. Update `android/app/build.gradle`** to reference key.properties (Flutter docs have the exact snippet).

**4. Build the bundle:**
```bash
flutter build appbundle --release
```

**5. Submit:**
- Go to https://play.google.com/console
- Create a new app
- Upload the `.aab` file under **Production** or **Internal Testing**
- Fill in store listing (name, description, screenshots)
- Submit for review (~3 days)

---

### Apple App Store

**Requirements:** You need an Apple Developer account ($99/year) at https://developer.apple.com

**1. Update Bundle ID:**

In Xcode → Runner target → General → Bundle Identifier:
Change `com.example.familyLegacyQuest` to something unique like `com.yourname.familylegacyquest`

**2. Set up signing:**

Xcode → Runner → Signing & Capabilities:
- Check **Automatically manage signing**
- Select your Apple Developer team

**3. Archive and upload:**
```bash
flutter build ipa
open ios/Runner.xcworkspace
```

In Xcode: **Product** → **Archive** → **Distribute App** → **App Store Connect** → Upload

**4. Submit on App Store Connect:**
- Go to https://appstoreconnect.apple.com
- Create a new app
- Fill in metadata, upload screenshots
- Select the uploaded build
- Submit for review (~1-2 days)

---

### TestFlight (iOS Beta Testing — recommended first)

Same as App Store upload, but in App Store Connect:
- Go to **TestFlight** tab
- Add internal or external testers by email
- They get a link to install immediately without App Store review

---

## 🔧 Troubleshooting

**`flutter doctor` shows issues**
→ Follow exactly what it says. Each item has a fix instruction.

**`pod install` fails on iOS**
```bash
cd ios
pod repo update
pod install
```

**Android build fails with SDK error**
→ Open Android Studio → SDK Manager → install the missing SDK version shown in the error.

**Images not loading**
→ Check your Supabase storage bucket is set to **Public** and has the correct policies (see web README).

**`supabaseUrl is required` error**
→ You haven't filled in your credentials in `lib/utils/constants.dart`

**Gradle build fails**
```bash
cd android
./gradlew clean
cd ..
flutter run
```

**CocoaPods version mismatch**
```bash
sudo gem update cocoapods
cd ios && pod update && cd ..
```

**App crashes on launch**
→ Run `flutter run --debug` and check the console output for the exact error.

---

## 📁 Project Structure

```
lib/
├── main.dart                    ← App entry + router
├── theme/
│   └── app_theme.dart           ← Colors, typography, widget themes
├── utils/
│   ├── constants.dart           ← Supabase credentials + app constants
│   └── prompts.dart             ← 250 story prompts
├── models/
│   └── models.dart              ← All data models
├── services/
│   └── supabase_service.dart    ← All Supabase DB/auth/storage calls
├── store/
│   └── app_state.dart           ← Global state with Provider
├── widgets/
│   ├── main_shell.dart          ← Bottom nav shell
│   └── shared_widgets.dart      ← Reusable UI components
└── screens/
    ├── auth/
    │   ├── login_screen.dart
    │   ├── signup_screen.dart
    │   └── forgot_password_screen.dart
    ├── dashboard/
    │   └── dashboard_screen.dart
    ├── family/
    │   └── family_screen.dart
    ├── stories/
    │   ├── stories_screen.dart
    │   ├── story_detail_screen.dart
    │   └── create_story_screen.dart
    ├── timeline/
    │   └── timeline_screen.dart
    ├── quests/
    │   └── quests_screen.dart
    ├── profile/
    │   └── profile_screen.dart
    └── notifications/
        └── notifications_screen.dart
```

---

## 🔗 Same Supabase Backend

The Flutter app and web app share the **exact same Supabase project**. A story posted on mobile appears on web instantly, and vice versa. Families, points, badges — all synced.

Both apps use:
- Same `schema.sql`
- Same storage buckets (`story-images`, `avatars`)
- Same RLS policies
- Same Supabase project URL and anon key

---

## 💡 Tips for Each Platform

**Grandparent-friendly (iOS/Android):**
- The UI uses large touch targets and clear labels
- Font sizes are generous (14–24px)
- Errors are shown as friendly Snackbars, not raw exceptions

**Performance:**
- Images are cached with `CachedNetworkImage`
- Stories paginate 15 at a time with infinite scroll
- State is minimal and local to each screen where possible

**Offline note:**
- The app requires internet for all features (Supabase is cloud-only)
- Add `connectivity_plus` package if you want to show offline messages
