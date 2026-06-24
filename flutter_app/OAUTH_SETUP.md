# Google Cloud OAuth 2.0 Integration & Setup Guide

This guide ensures full credentials setup for your Flutter E-Commerce Product Manager app so you can sync with Google Drive and Excel sheets.

---

## 📋 Table of Contents
1. [Google Cloud Console Project Setup](#-1-google-cloud-console-project-setup)
2. [Configuring the OAuth Consent Screen](#-2-configuring-the-oauth-consent-screen)
3. [Generating OAuth 2.0 Client IDs](#-3-generating-oauth-20-client-ids)
    - [Web Application (Chrome/Edge/Web Preview)](#a-web-application-web-preview)
    - [Android Client ID](#b-android-client-id)
    - [iOS Client ID](#c-ios-client-id)
4. [Project Environment Setup (.env)](#-4-project-environment-setup-env)
5. [Integrating Client ID inside Flutter Code](#-5-integrating-client-id-inside-flutter-code)
6. [Testing the Integration](#-6-testing-the-integration)

---

## 🏗️ 1. Google Cloud Console Project Setup

1. Open the [Google Cloud Console](https://console.cloud.google.com/).
2. Click on the project dropdown at the top navigation bar and choose **New Project**.
3. Name your project (e.g., `Smart Product Manager`) and click **Create**.
4. Search for the following APIs and click **Enable** on each:
   - **Google Drive API**: Required to upload/download files from the user's personal drive.
   - **Google Sheets API**: Required to update spreadsheets dynamically.

---

## 🔒 2. Configuring the OAuth Consent Screen

Before generating APIs or client keys, you must set up the consent screen:

1. In the left-hand menu, navigate to **APIs & Services** > **OAuth consent screen**.
2. Select **External** as the User Type and click **Create**.
3. Fill out the **App Information**:
   - **App name**: `Smart Product Manager`
   - **User support email**: *Select your Google email*
   - **Developer contact information**: *Add your email*
4. Click **Save and Continue**.
5. Moving to **Scopes**:
   - Click **Add or Remove Scopes**.
   - Manually search and add the following scopes:
     - `https://www.googleapis.com/auth/drive.file` (Required to create/edit spreadsheets)
     - `https://www.googleapis.com/auth/drive.metadata.readonly`
     - `https://www.googleapis.com/auth/spreadsheets`
6. Under **Test Users**:
   - Click **Add Users**.
   - Add your test Google accounts (e.g., `eyadmufleh1@gmail.com`). *During OAuth beta, only listed test accounts are allowed to log in!*
7. Click **Save and Continue** to finish.

---

## 🔑 3. Generating OAuth 2.0 Client IDs

Create client credentials for each client platform (Web/Android/iOS) you wish to support.

### A. Web Application (Web Preview)
This Client ID is **mandatory** to bypass the `Missing required parameter client_id` error when executing the app inside standard web browsers.

1. Navigate to **APIs & Services** > **Credentials**.
2. Click **+ Create Credentials** at the top, and select **OAuth client ID**.
3. Set the **Application type** to `Web application`.
4. Name it `Product Manager Web`.
5. Under **Authorized JavaScript origins**, click **+ Add URI** and add:
   - `http://localhost:1234` (standard local development port)
   - `https://ais-dev-3x7flb7aqkdmarcorlwb5r-969613823262.europe-west2.run.app` (your AI Studio preview URL)
6. Under **Authorized redirect URIs**, click **+ Add URI** and add:
   - `http://localhost:1234/`
   - `https://ais-dev-3x7flb7aqkdmarcorlwb5r-969613823262.europe-west2.run.app/`
7. Click **Create** and copy the generated **Client ID** (it ends with `.apps.googleusercontent.com`).

---

### B. Android Client ID
Required to run Google Sign-In inside Android APK Releases.

1. Click **+ Create Credentials** > **OAuth client ID**.
2. Choose **Android** as the Application type.
3. Set the **Package name** exactly as defined in your Android configuration:
   - Usually `com.example.product_manager` or your customized App Id name.
4. To fetch your keystore **SHA-1 Fingerprint**:
   - Run the following terminal command at your root project folder:
     ```bash
     keytool -list -v -keystore ./android/app/debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
   - Alternatively, on local development, locate your debug keystore (`~/.android/debug.keystore`) and run:
     ```bash
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
   - Copy the SHA-1 hexadecimal string from the command output.
5. Paste the **SHA-1 fingerprint** in Google Cloud Console and click **Create**.

---

### C. iOS Client ID
Required to run Google Sign-In on iOS devices (Simulators & Physical Devices).

1. Click **+ Create Credentials** > **OAuth client ID**.
2. Choose **iOS** as the Application type.
3. Set the **Bundle ID** matching your iOS runner (e.g. `com.example.productManager`).
4. Click **Create**.
5. Once created, click **Download JSON** in the credentials row or note the **Client ID** and the **iOS URL Scheme** (which is the reversed client ID like `com.googleusercontent.apps.xxxx`).

---

## ⚙️ 4. Project Environment Setup (.env)

Modify your environment file `/.env` to include your new Google Client ID:

```env
GEMINI_API_KEY=your_gemini_api_key_goes_here
GOOGLE_CLIENT_ID=XXXX-XXXXXXXXXXXXXXXXXXXXXX.apps.googleusercontent.com
```

### Passing Env to Flutter builds

When running or building your app, utilize the native `--dart-define-from-file` parameter to inject these parameters into compilation constants securely.

- **For Debugging/Testing:**
  ```bash
  flutter run -d chrome --dart-define-from-file=.env
  ```
- **For Building Web Release:**
  ```bash
  flutter build web --release --dart-define-from-file=.env
  ```
- **For Building Android Release APK:**
  ```bash
  flutter build apk --release --dart-define-from-file=.env
  ```

---

## 💻 5. Integrating Client ID inside Flutter Code

Below is the code snippet used in our `GoogleDriveService` class to dynamically load credentials.

### Google Sign-In Initialization
```dart
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

class GoogleDriveService extends ChangeNotifier {
  String _clientId = '';

  // Allows fallback to build-time environment variable, or manual override from UI settings
  GoogleSignIn get _googleSignIn {
    return GoogleSignIn(
      clientId: _clientId.isNotEmpty 
          ? _clientId 
          : const String.fromEnvironment('GOOGLE_CLIENT_ID'),
      scopes: [
        drive.DriveApi.driveFileScope,
        drive.DriveApi.driveMetadataScope,
        'https://www.googleapis.com/auth/spreadsheets',
      ],
    );
  }
}
```

### Necessary Configuration for Native iOS (`ios/Runner/Info.plist`)
Copy and paste this scheme under the `<dict>` tag of your `/ios/Runner/Info.plist` file, replaced with your reverse client ID:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <!-- REVERSED_CLIENT_ID of your iOS OAuth Credential, e.g. com.googleusercontent.apps.1234-abcd -->
      <string>com.googleusercontent.apps.YOUR_IOS_CLIENT_ID_REVERSED</string>
    </array>
  </dict>
</array>
```

---

## 🧪 6. Testing the Integration

1. Launch your application with the proper environment parameters inserted:
   ```bash
   flutter run --dart-define-from-file=.env
   ```
2. Navigate to **الإعدادات** (Settings).
3. If not already loaded, paste the Web client ID in the **معرف العميل (Google Client ID)** input field, then press **حفظ** (Save).
4. Tap **تسجيل الدخول باستخدام Google** (Sign in with Google).
5. Accept the scopes prompt on the browser modal and start synchronizing products.
