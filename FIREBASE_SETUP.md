# Firebase Setup Guide for Campus Events App

## 🔥 Firebase Configuration Required

To complete the authentication setup, you need to provide the following Firebase configuration files:

### 1. Google Services Configuration

**For Android:**
- File: `google-services.json`
- Location: `android/app/google-services.json`
- How to get: Firebase Console > Project Settings > General > Your apps > Android app > Download

**For iOS (if needed):**
- File: `GoogleService-Info.plist`
- Location: `ios/Runner/GoogleService-Info.plist`

### 2. Firebase Project Setup

1. **Create Firebase Project:**
   - Go to [Firebase Console](https://console.firebase.google.com/)
   - Create a new project or select existing one
   - Add Android app with package name: `com.university.schedule.campus_events`

2. **Enable Authentication:**
   - Go to Authentication > Sign-in method
   - Enable Google Sign-In
   - Add your app's SHA-1 fingerprint

3. **Enable Cloud Firestore (Optional):**
   - Go to Firestore Database
   - Create database in test mode
   - Set up security rules as needed

### 3. Get SHA-1 Fingerprint

Run this command in your project terminal:
```bash
cd android
./gradlew signingReport
```

Look for the SHA-1 fingerprint under "Variant: debug" and add it to Firebase Console.

### 4. Current Implementation Features

✅ **Landing Page** - Beautiful animated introduction screen
✅ **Sign-In Screen** - Google Sign-In with error handling
✅ **Authentication Service** - Complete Firebase Auth integration
✅ **User Profile** - Displays Firebase user information
✅ **State Management** - AuthProvider for app-wide auth state
✅ **Auto-routing** - AuthWrapper handles authenticated/unauthenticated states

### 5. What Works Now (Without Firebase)

- App launches with landing page
- UI navigation between screens
- Beautiful animations and theme consistency
- Error handling for missing Firebase config

### 6. What Will Work After Firebase Setup

- Google Sign-In authentication
- User profile with real data
- Persistent login state
- User preferences storage
- Sign-out functionality

### 7. Firebase Services Integrated

- **Firebase Auth** - Google Sign-In
- **Cloud Firestore** - User data storage
- **SharedPreferences** - Local preferences

### 8. Test the App

Run the app to see the new authentication flow:
```bash
flutter run
```

The app will show:
1. Landing page with "Get Started" button
2. Sign-in page with Google Sign-In button
3. Profile screen with user information (after auth)

---

**Note:** The app will gracefully handle missing Firebase configuration and show appropriate error messages. Once you add the configuration files, restart the app to enable full authentication features.
