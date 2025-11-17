# How to Run UI Demo

This guide will help you view all the UI pages of your app on your phone or in a browser.

## Quick Start - Run on Phone

**Using the batch file (Windows):**
1. Connect your phone via USB
2. Enable USB debugging on your phone
3. Double-click `run_ui_demo.bat`
4. The app will automatically run on your connected phone

**Manual command:**
```bash
flutter run --target lib/main_demo.dart
```

Flutter will automatically detect and use your connected phone. If multiple devices are connected, it will prompt you to choose one.

## Quick Start - Run in Browser

1. **Enable Flutter Web** (if not already enabled):
   ```bash
   flutter config --enable-web
   ```

2. **Run the Demo App**:
   ```bash
   flutter run -d chrome --target lib/main_demo.dart
   ```

   Or if you want to specify a different browser:
   ```bash
   flutter run -d edge --target lib/main_demo.dart
   ```

## What This Does

- The demo app (`lib/main_demo.dart`) creates a menu page that lists all your app screens
- You can click on any page name to navigate to that screen
- This allows you to view the UI of each page without needing Firebase authentication

## Available Pages

1. Login Page
2. Signup Page  
3. Home Page
4. Add Task Page
5. Notification Page
6. Edit Task Page
7. Edit File Page
8. Forgot Password
9. Notification Detail
10. Scanner Screen
11. Upload Page

## Setup for Phone

### Android:
1. Enable Developer Options (tap Build Number 7 times in Settings > About Phone)
2. Enable USB Debugging in Developer Options
3. Connect phone via USB
4. Accept the USB debugging prompt on your phone

### iOS:
1. Connect iPhone via USB
2. Trust the computer when prompted
3. Make sure you have Xcode installed (required for iOS development)

## Notes

- Firebase is now configured for web, so Firebase errors should be resolved
- Some Firebase features (like Firebase Messaging) may have limited functionality on web
- The UI will render properly, allowing you to see the design and layout of all pages
- To see fully functional pages with all features, use the original `main.dart` with Firebase configured
- Running on phone gives you the best mobile UI experience

## Troubleshooting

### Firebase Errors in Chrome

If you encounter Firebase errors:
1. Make sure Firebase web is properly configured in `firebase_options.dart`
2. If you see "app not found" errors, you may need to register a web app in Firebase Console and update the `appId` in `firebase_options.dart`
3. The demo app will continue to run even if Firebase initialization fails, so you can still view the UI

## Alternative: Run Original App

If you want to run the original app (with Firebase):
```bash
flutter run -d chrome
```

Make sure you have Firebase configured in `firebase_options.dart` for this to work.

