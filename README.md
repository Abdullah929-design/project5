# FLUTTER CAM SCANNER — PDF EDITOR APP

A full-featured Flutter document scanner and PDF editor app with camera capture, image processing (crop / deskew / threshold), PDF generation, sharing, and optional Firebase-backed features (auth, Firestore, messaging/notifications). It includes a demo UI you can run quickly and a production-ready main entry that integrates with Firebase.

I reviewed the repository files (pubspec.yaml, lib/, RUN_UI_DEMO.md and Scanner_Screen.dart) to extract available features and run instructions and used them to create this README.

---

## Key features
- Capture documents using the device camera (camera integration + camera preview).
- Image processing: cropping, grayscale, adaptive thresholding, basic contrast/brightness handling.
- Create, save and share PDFs from scanned pages.
- Edit pages: reorder, crop, rotate, remove.
- File picker / import images, export to device storage.
- Firebase integrations (optional): Authentication, Firestore, Cloud Messaging (push notifications), and cloud storage/upload flows referenced in code.
- Local notifications and Firebase message handling.
- Demo UI (quick-start) and full app entry points.

---

## Stack
- Language(s): Dart (Flutter)
- Framework / runtime: Flutter (project targets multiple platforms: Android, iOS, Web, Windows, macOS, Linux)
- Notable libraries (from pubspec):
  - firebase_core, firebase_auth, cloud_firestore, firebase_messaging
  - camera, image_picker, image, image_picker
  - google_mlkit_text_recognition (ML text recognition)
  - pdf, syncfusion_flutter_pdfviewer
  - file_picker, path_provider, path
  - permission_handler, share_plus
  - flutter_local_notifications
  - (and others listed in pubspec.yaml)

---

## Project layout (top-level)
```
.android/ or android/         Android project files (platform integration)
.ios/ or ios/                 iOS project files (platform integration)
lib/
  main.dart                   Production app entry (Firebase-enabled)
  main_demo.dart              Quick UI demo entry (no Firebase required)
  firebase_options.dart       Firebase config (replace/generate for your project)
  notification_services.dart  Notification handling
  screens/
    Scanner_Screen.dart       Camera + scanning UI + image processing core
    home_page.dart
    login_page.dart
    signup_page.dart
    upload_page.dart
    edit_file_page.dart
    edit_task_page.dart
    add_task_page.dart
    notification.dart
    notification_detail_screen.dart
assets/                       Icons, images and other assets
pubspec.yaml                  Flutter manifest & dependencies
pubspec.lock
RUN_UI_DEMO.md                Quick steps to run the demo UI
run_ui_demo.bat               Windows helper to run the demo
README.md
```

How it fits together:
- `main_demo.dart` provides a fast way to run the UI locally (bypasses Firebase flows).
- `main.dart` initializes Firebase, Firebase Messaging, and sets up notification handlers — intended for full app builds that use backend services.
- `lib/screens/Scanner_Screen.dart` contains the camera capture, cropping, and image processing logic used to build documents before exporting to PDF.

---

## Prerequisites
- Flutter SDK (project references Dart/Flutter SDK versions in pubspec — use a recent stable Flutter >= 3.7).
- For Android builds: Android SDK + Android Studio / build tools.
- For iOS builds: Xcode and CocoaPods (macOS required).
- If you use Firebase features: a Firebase project and platform config files (see the Firebase setup section).

---

## Quick start — demo UI (recommended for first run)
The repository includes a fast demo entry that lets you exercise the UI without Firebase setup.

1. Clone the repo:
   git clone https://github.com/Abdullah929-design/FLUTTER-CAM-SCANNER-PDF-EDITOR-APP.git
   cd FLUTTER-CAM-SCANNER-PDF-EDITOR-APP

2. Install dependencies:
   flutter pub get

3. Run the demo UI:
   - From command line (any platform/device):
     flutter run --target lib/main_demo.dart
   - On Windows (helper exists):
     double-click or run the included `run_ui_demo.bat`, or run it in the terminal.

4. The demo creates a UI with pages for Login, Signup, Home, Scanner, Upload, Edit, Notifications, etc. The demo provides a quick, local-only experience.

(See RUN_UI_DEMO.md for a concise walkthrough and alternative commands.)

---

## Run the full app (with Firebase)
If you want the app with Firebase features (auth, Firestore, push notifications):

1. Create a Firebase project at https://console.firebase.google.com/.

2. Add Android/iOS apps to your Firebase project and register bundle IDs/package names you use.

3. Download and add platform config files:
   - Android: google-services.json -> place in android/app/
   - iOS: GoogleService-Info.plist -> place in ios/Runner/

4. (Recommended) Use the FlutterFire CLI to configure and generate firebase_options.dart:
   - Install CLI: dart pub global activate flutterfire_cli
   - From repo root run:
     flutterfire configure --project=<YOUR_FIREBASE_PROJECT_ID>
   This creates/updates `lib/firebase_options.dart`. The repo already contains a firebase_options.dart placeholder — replace it with your generated file.

5. Install packages:
   flutter pub get

6. Run the app:
   flutter run --target lib/main.dart

Notes:
- Push notifications require Firebase Cloud Messaging setup + proper provisioning on iOS (APNs certificate or Authentication Key) and Android configuration (proper manifest entries and SHARED_ID when needed).
- If you use Firestore or Storage, update security rules and ensure authenticated users can read/write as intended.

---

## Building for release
- Android APK:
  flutter build apk --release
- Android App Bundle:
  flutter build appbundle
- iOS:
  flutter build ios
  (Open the generated Xcode workspace to set signing and submit to App Store)
- Web:
  flutter build web

---

## Required permissions
Make sure the platform manifests include the required permissions:

Android (in android/app/src/main/AndroidManifest.xml):
- CAMERA
- WRITE_EXTERNAL_STORAGE / READ_EXTERNAL_STORAGE (or use scoped storage)
- INTERNET
- FOREGROUND_SERVICE (if background uploads/foreground notifications are used)

iOS (in ios/Runner/Info.plist):
- NSCameraUsageDescription
- NSPhotoLibraryUsageDescription
- NSPhotoLibraryAddUsageDescription
- NSMicrophoneUsageDescription (if recording audio)

Adjust permission text to explain why you need access (App Store / Play Store requirement).

---

## Common troubleshooting
- Firebase errors: ensure `firebase_options.dart` matches your Firebase project and correct google-services files are placed. Re-run `flutterfire configure` if you change project settings.
- Camera issues: on iOS, ensure camera usage keys are in Info.plist and you have proper platform entitlements. On Android, ensure runtime permissions are requested (permission_handler is included).
- ML text recognition or PDF viewer problems: check the package versions in `pubspec.yaml`. Some packages require native changes or specific AndroidX / iOS deployment targets.

---

## Notes / Caveats
- Some Firebase features in the project expect backend configuration and proper initialization; if you don't want Firebase features, use `main_demo.dart` or remove/disable Firebase package usage.
- The code contains image processing flows that perform CPU-bound operations (grayscale, thresholding). Performance may vary by device.
- If you rely on cloud upload/Firestore, confirm your Firebase rules and billing plan matches expected usage.

---

## Contributing
Contributions, improvements, and bug reports are welcome:
1. Fork the repository.
2. Create a feature branch: git checkout -b feature/your-feature
3. Commit changes and open a PR with a clear description and testing steps.

If you plan to add new platform-level capabilities (APNs, Play services, background services), document any platform changes clearly.

---

## License
No license file is included in this repository. If you plan to share or allow contributions, add a LICENSE file (for example MIT, Apache-2.0) so others know the terms.

---

## Contact / Credits
- Author / repo: Abdullah929-design
- Built with Flutter and community packages listed in pubspec.yaml.
- Parts of the scanning UI and image processing are implemented in `lib/screens/Scanner_Screen.dart`.

---

## Next steps
If you want, I can:
- Add a shorter README badge header with build/status badges,
- Generate a CONTRIBUTING.md template,
- Or produce platform-specific manifest/Info.plist examples for camera + storage + notifications.
