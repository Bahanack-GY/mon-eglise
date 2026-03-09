# MyChurch - Deployment Guide

## App Information

- **App Name**: MyChurch
- **Package Name (Android)**: com.mychurch.app
- **Bundle Identifier (iOS)**: com.mychurch.app
- **Version**: 1.0.0+1

## Brand Colors

- **Primary**: #125777 (Dark blue)
- **Secondary**: #207d92 (Teal blue)
- **Accent**: #3bbec7 (Bright blue-cyan)

## Prerequisites

Before building for production, ensure you have:

1. **Flutter SDK** installed (version 3.9.2 or higher)
2. **Android Studio** for Android builds
3. **Xcode** (macOS only) for iOS builds
4. **Java JDK 11** or higher

## Android Deployment

### 1. Update Version

Edit `pubspec.yaml`:
```yaml
version: 1.0.0+1  # version+buildNumber
```

### 2. Generate Keystore (First time only)

```bash
keytool -genkey -v -keystore ~/mychurch-release-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias mychurch
```

### 3. Configure Signing

Create `android/key.properties`:
```properties
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=mychurch
storeFile=<path-to-your-keystore>/mychurch-release-key.jks
```

Update `android/app/build.gradle.kts` to uncomment the signing config:
```kotlin
signingConfig = signingConfigs.getByName("release")
```

### 4. Build APK

```bash
flutter clean
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### 5. Build App Bundle (Google Play)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

## iOS Deployment

### 1. Update Bundle Identifier

Already configured as: `com.mychurch.app`

### 2. Configure Signing in Xcode

1. Open `ios/Runner.xcworkspace` in Xcode
2. Select "Runner" target
3. Go to "Signing & Capabilities"
4. Select your team
5. Ensure automatic signing is enabled

### 3. Update Version

Version is automatically pulled from `pubspec.yaml`

### 4. Build for iOS

```bash
flutter clean
flutter build ios --release
```

### 5. Archive and Upload

1. Open Xcode
2. Product > Archive
3. Upload to App Store Connect

## Permissions Configured

### Android

- ✅ Internet access
- ✅ Network state
- ✅ Camera (for profile pictures)
- ✅ Read/Write external storage
- ✅ Read media images

### iOS

- ✅ Camera usage
- ✅ Photo library access
- ✅ Photo library additions
- ✅ Network access

## App Features Configured

- ✅ Multi-language support (EN, FR)
- ✅ Dark mode support
- ✅ Adaptive icons (Android)
- ✅ Splash screen
- ✅ Code optimization (ProGuard)
- ✅ Resource shrinking
- ✅ MultiDex support

## Testing

### Debug Build

```bash
flutter run --debug
```

### Release Build (Testing)

```bash
# Android
flutter run --release

# iOS
flutter run --release
```

## Store Listing Assets

### Required Screenshots

- **Android**:
  - Phone: 16:9 or 9:16 (1080x1920 or 1920x1080)
  - Tablet: 16:9 or 9:16 (2048x2732 or 2732x2048)

- **iOS**:
  - iPhone 6.7": 1290x2796
  - iPhone 6.5": 1284x2778
  - iPad Pro 12.9": 2048x2732

### App Icon

- Already configured in:
  - `android/app/src/main/res/mipmap-*/ic_launcher.png`
  - `ios/Runner/Assets.xcassets/AppIcon.appiconset/`

### Feature Graphic (Android)

- Size: 1024x500
- Create using brand colors: #125777, #207d92, #3bbec7

## Troubleshooting

### Android Build Fails

```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter build apk
```

### iOS Build Fails

```bash
cd ios
pod deintegrate
pod install
cd ..
flutter clean
flutter build ios
```

### Asset Not Found

```bash
flutter clean
flutter pub get
flutter run
```

## Environment Variables

For production builds, ensure:

1. API endpoints are pointing to production servers
2. Debug logging is disabled
3. Analytics keys are configured
4. Firebase configuration files are in place:
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`

## Security Notes

⚠️ **Important**:
- Never commit `key.properties` to version control
- Keep your keystore file secure and backed up
- Use environment variables for sensitive data
- Enable ProGuard for release builds (already configured)

## Support

For issues or questions, contact the development team.

---

**Last Updated**: November 2024
**Version**: 1.0.0
