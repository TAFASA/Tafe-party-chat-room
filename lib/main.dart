name: Build Party Earn APK

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.0'
          channel: 'stable'

      - name: Create Android Project & Configure
        run: |
          flutter create . --platforms=android
          sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 21/g' android/app/build.gradle.kts || sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 21/g' android/app/build.gradle
          sed -i 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/g' android/app/build.gradle.kts || sed -i 's/compileSdkVersion flutter.compileSdkVersion/compileSdkVersion 37/g' android/app/build.gradle

      - name: Copy Firebase Config
        run: |
          if [ -f google-services.json ]; then
            cp google-services.json android/app/
          fi

      - name: Get Packages & Build APK
        run: |
          flutter pub get
          flutter build apk --release

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: Party-Earn-App
          path: build/app/outputs/flutter-apk/app-release.apk
