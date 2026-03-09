# Android App Signing Configuration

## For Production Release

To sign your Android app for production release, follow these steps:

### 1. Generate a Release Keystore

Run this command in your terminal:

```bash
keytool -genkey -v -keystore ~/mychurch-release-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias mychurch
```

You'll be prompted to enter:
- Keystore password (remember this!)
- Key password (remember this!)
- Your name and organization details

**IMPORTANT**: Keep your keystore file safe and backed up! If you lose it, you cannot update your app on Google Play.

### 2. Create key.properties File

Create a file at `android/key.properties` with the following content:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=mychurch
storeFile=/Users/yourusername/mychurch-release-key.jks
```

**IMPORTANT**: Add `key.properties` to `.gitignore` to avoid committing sensitive data!

### 3. Update build.gradle.kts

In `android/app/build.gradle.kts`, add this code before the `android` block:

```kotlin
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

Then, add the signing config:

```kotlin
android {
    // ... existing config ...

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("release")
            // ... rest of release config ...
        }
    }
}
```

### 4. Build the Release APK

```bash
flutter build apk --release
```

Or for App Bundle (recommended for Google Play):

```bash
flutter build appbundle --release
```

### 5. Test the Release Build

Before uploading to Google Play:

```bash
flutter install --release
```

## Security Checklist

- ✅ Keystore file is backed up in a secure location
- ✅ `key.properties` is added to `.gitignore`
- ✅ Passwords are stored securely (not in version control)
- ✅ Only authorized team members have access to the keystore
- ✅ ProGuard is enabled for code obfuscation

## Troubleshooting

### "Keystore was tampered with" error

Your password might be incorrect. Try generating a new keystore.

### "Signing config not found"

Make sure `key.properties` exists and has the correct format.

### Build fails with signing error

Check that the `storeFile` path in `key.properties` is correct and the file exists.

## For Development

Development builds use the debug keystore automatically. No configuration needed.

```bash
flutter run --debug
```
