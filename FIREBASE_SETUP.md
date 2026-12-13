# Firebase Integration Guide (Auth & Cloud Firestore)

The app already includes the **Sign In / Create Account / Continue as Guest** UI (`auth_screen.dart`), the **Account** section in Settings, and live **Report → Scam Alerts** (`alert_store.dart`) backed locally.  
Follow these steps to connect **Firebase Auth + Cloud Firestore** on the free Spark plan (no credit card required).

---

## 1. Create a Free Firebase Project
1. Go to [console.firebase.google.com](https://console.firebase.google.com/) and click **Create a project** (name it `scam-shield-ai`).
2. Keep the **Spark (Free)** plan (Google Analytics is optional).

## 2. Enable Authentication Providers
1. In the left sidebar, open **Build → Authentication → Get started**.
2. Open the **Sign-in method** tab and enable:
   - **Email/Password** (toggle **Enable** → Save)
   - **Anonymous** (for **Continue as Guest** → toggle **Enable** → Save)

## 3. Create Cloud Firestore Database
1. In the left sidebar, open **Build → Firestore Database → Create database**.
2. Choose a nearby region (e.g. `asia-south1` or `eur3`), select **Start in production mode**, and click **Create**.
3. Open the **Rules** tab and paste these security rules, then click **Publish**:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Each user can only read/write their own scan history
    match /users/{userId}/scans/{scanId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }

    // Authenticated users (including guests) can read alerts and submit valid reports
    match /scam_alerts/{alertId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null
        && request.resource.data.keys().hasAll(['category', 'details', 'createdAt'])
        && request.resource.data.category is string
        && request.resource.data.details is string
        && request.resource.data.details.size() > 0
        && request.resource.data.details.size() <= 1000;
      allow update, delete: if false;
    }
  }
}
```

## 4. Connect Flutter with FlutterFire CLI
Run these commands in your terminal:

```powershell
# 1. Install Firebase & FlutterFire CLI (one-time)
npm install -g firebase-tools
dart pub global activate flutterfire_cli

# 2. Sign in to Google / Firebase
firebase login

# 3. Configure this Flutter project (select scam-shield-ai, Android + Web/iOS)
cd app
flutterfire configure

# 4. Install Firebase Flutter packages
flutter pub add firebase_core firebase_auth cloud_firestore
```

This generates `app/lib/firebase_options.dart` and `app/android/app/google-services.json`.

> **Note on `.gitignore`:** `google-services.json`, `GoogleService-Info.plist`, and `firebase_options.dart` are excluded in `.gitignore` so project API keys/configs are not pushed publicly to GitHub. Share them privately among teammates or re-run `flutterfire configure` locally.

---

## 5. Wire the 4 `FIREBASE_HOOK` Places in Code
Search the project for `FIREBASE_HOOK:` — every spot is already marked!

### A. `app/lib/main.dart`
Import `firebase_core` and `firebase_options.dart`, then initialize Firebase right after `WidgetsFlutterBinding.ensureInitialized()`:
```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

### B. `app/lib/services/auth_service.dart`
Replace the `SharedPreferences` demo logic at each `// FIREBASE_HOOK:` comment with `FirebaseAuth.instance`:
- `load()`: read `FirebaseAuth.instance.currentUser` (`uid`, `email`, `displayName`, `isAnonymous`).
- `signIn(...)`: call `FirebaseAuth.instance.signInWithEmailAndPassword(email: normEmail, password: password)`.
- `signUp(...)`: call `FirebaseAuth.instance.createUserWithEmailAndPassword(...)` and `cred.user?.updateDisplayName(cleanName)`.
- `continueAsGuest()`: call `FirebaseAuth.instance.signInAnonymously()`.
- `signOut()`: call `FirebaseAuth.instance.signOut()`.

*(Catch `FirebaseAuthException` and return `e.message` so the inline error banner in `AuthScreen` shows clean Firebase errors automatically.)*

### C. `app/lib/services/scan_store.dart`
At the two `// FIREBASE_HOOK:` comments:
- When `FirebaseAuth.instance.currentUser` is signed in and not anonymous (`!user.isAnonymous`), sync `result.toJson()` to `FirebaseFirestore.instance.collection('users').doc(user.uid).collection('scans').doc(result.id)`.
- On `load()`, fetch from `users/{uid}/scans` ordered by `scannedAt` descending and merge/cache locally.

### D. `app/lib/services/alert_store.dart`
At the two `// FIREBASE_HOOK:` comments:
- In `load()`: read `FirebaseFirestore.instance.collection('scam_alerts').orderBy('createdAt', descending: true).limit(30).get()`.
- In `submitReport(...)`: call `FirebaseFirestore.instance.collection('scam_alerts').add({'category': mapped, 'details': cleanDetails, 'createdAt': FieldValue.serverTimestamp()})`.

---

## 6. Test Before Merging Back
```powershell
cd app
flutter analyze
flutter test
flutter run
```
Verify:
1. Create Account & Sign In appear in **Firebase Console → Authentication → Users**.
2. Submitting a report in **Report a scam** adds a document in **Firestore → `scam_alerts`** and shows up live in the **Alerts** tab.
3. **Continue as Guest** signs in anonymously and works cleanly.
