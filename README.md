# Swatchroom • Color Palette Generator

Extract the ZIP and open the folder containing pubspec.yaml in VS Code. The project targets your Flutter 3.47.7 stable setup with Dart 3.13.5, JDK 17 and Android SDK 36. It uses Gradle 9.3.1. No new Flutter project is needed.

## Windows release APK

Double-click build-apk.bat. The PowerShell helper runs from the correct folder and uses Downloads/gradle-9.3.1-bin.zip if present, after checking its SHA-256. Leave that archive zipped. It restores the portable wrapper URL after the build. Internet may be needed for dependencies. If PowerShell scripts are restricted, run the standard commands below from the project folder.

    flutter pub get
    flutter build apk --release

The APK is build/app/outputs/flutter-apk/app-release.apk. The default release mode uses the automatic debug key for personal installation. No manual password setup is required. The package com.example.swatchroom is separate from Quick Notes.

## Chrome preview

    flutter pub get
    flutter run -d chrome --web-port=7358

Android uses sqflite. Chrome uses browser storage via package:web. Data is separate. Use a consistent browser profile and port. Flutter can use a temporary Chrome profile. For persistence across preview sessions run flutter run -d web-server --web-port=7358 and open http://localhost:7358 in your normal browser. The offline target is Android.

## Branding and publishing

The navy, coral, gold and mint swatch fan appears in assets/logo.png (1024 square), docs/store-icon.png (512 square), web/favicon.png and Android launcher, adaptive and splash resources. System typography and Flutter Material icons avoid external font downloads in the Android app.

Before public distribution, replace support@example.com and [Developer name] in lib/main.dart and assets/*.txt. Fill in [Effective date] and review both policies. Run dart tool/legal.dart to regenerate docs/privacy.html and docs/terms.html and host them. Email uses url_launcher. Set a unique applicationId in android/app/build.gradle.kts before first publication. Keep the Kotlin package aligned with the namespace.

For Play, configure an upload key and copy android/key.properties.example to android/key.properties with your private signing details. Keep those files private. When configured the project selects the upload signing profile. Verify the certificate before distributing. Update version in pubspec.yaml, lib/main.dart and assets/about.txt. Run flutter build appbundle --release and test the signed bundle. Never submit the automatically debug-signed build.

## QA

Dart analysis and 6,000 seeded palette generations with lock, range and HEX round-trip checks were run. See docs/checks.txt. Run dart tool/check.dart to repeat. The compact widget test scrolls controls into view before tapping. Flutter widget, Windows script, Android and Chrome runtime tests were not executed here. Run flutter analyze and flutter test locally. Check editing, locking, undo, saving, restarts, copying, delete confirmation, email and dark mode before distribution.
