# Firebase Database Setup Instructions

## Overview
This app uses Firebase Firestore to store and share user locations in real-time. When a user enables location sharing, their location is saved to Firebase every 5 seconds with their nickname.

## Database Structure

### Collection: `locations`

Each document in the `locations` collection represents a user's shared location:

**Document ID**: User's nickname (lowercase, spaces replaced with underscores)
**Example**: `john_doe`, `alice_smith`

**Document Fields**:
```json
{
  "nickname": "John Doe",
  "latitude": 40.7128,
  "longitude": -74.0060,
  "timestamp": "2024-01-15T10:30:00Z",
  "updatedAt": "2024-01-15T10:30:00.000Z"
}
```

**Field Descriptions**:
- `nickname` (string): The user's display nickname
- `latitude` (number): Current latitude coordinate
- `longitude` (number): Current longitude coordinate
- `timestamp` (timestamp): Server timestamp when location was saved
- `updatedAt` (string): ISO 8601 formatted timestamp of last update

## Firebase Project Setup

### Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project" or select an existing project
3. Follow the setup wizard:
   - Enter project name (e.g., "Location Share")
   - Enable/disable Google Analytics (optional)
   - Click "Create project"

### Step 2: Add Android App

1. In Firebase Console, click the Android icon (or "Add app")
2. Enter package name: `com.example.mobile`
   - Check `android/app/build.gradle.kts` for actual package name
3. Register app
4. Download `google-services.json`
5. Place the file in: `android/app/google-services.json`

### Step 3: Add iOS App (if needed)

1. In Firebase Console, click the iOS icon
2. Enter bundle ID (check `ios/Runner/Info.plist`)
3. Register app
4. Download `GoogleService-Info.plist`
5. Place the file in: `ios/Runner/GoogleService-Info.plist`

### Step 4: Enable Firestore Database

1. In Firebase Console, go to "Firestore Database"
2. Click "Create database"
3. Choose location (select closest to your users)
4. Start in **test mode** (we'll update security rules next)
5. Click "Enable"

### Step 5: Configure Security Rules

1. Go to Firestore Database → Rules tab
2. Replace the default rules with:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Locations collection - allow read/write for authenticated users
    // For development/testing, you can use:
    match /locations/{document=**} {
      allow read, write: if true; // ⚠️ Only for development!
    }
    
    // Production rules (recommended):
    // match /locations/{document=**} {
    //   allow read: if request.auth != null;
    //   allow write: if request.auth != null && 
    //                request.resource.data.nickname == request.auth.uid;
    // }
  }
}
```

**⚠️ Important**: The development rule (`allow read, write: if true`) allows anyone to read/write. For production, implement proper authentication and security rules.

### Step 6: Update Android Configuration

✅ **Already Configured!** The Google Services plugin has been added to the project.

**What was done:**
1. Added Google Services plugin to `android/settings.gradle.kts`:
   ```kotlin
   plugins {
       id("com.google.gms.google-services") version "4.4.0" apply false
   }
   ```

2. Applied the plugin in `android/app/build.gradle.kts`:
   ```kotlin
   plugins {
       id("com.google.gms.google-services")
   }
   ```

**Next Step:** Place your `google-services.json` file in `android/app/` directory (see Step 2).

### Step 7: Update iOS Configuration (if needed)

1. Open `ios/Runner.xcworkspace` in Xcode
2. Drag `GoogleService-Info.plist` into the Runner folder
3. Ensure it's added to the target

## Data Flow

### When Location Sharing is Enabled:

1. User enables toggle in the app
2. Current location is immediately saved to Firestore
3. Location updates every **5 seconds** with:
   - Fresh GPS coordinates
   - User's nickname
   - Updated timestamp

### When Location Sharing is Disabled:

1. User disables toggle
2. Location document is deleted from Firestore
3. Periodic updates stop

## Code Implementation

### Service: `lib/services/firebase_service.dart`

**Key Methods**:
- `saveLocation()`: Saves/updates location with nickname
- `updateLocation()`: Updates existing location
- `deleteLocation()`: Removes location when sharing disabled
- `getSharedLocations()`: Stream of all shared locations

### Usage in Map Screen:

```dart
// Save location when toggle enabled
await FirebaseService.saveLocation(
  latitude: position.latitude,
  longitude: position.longitude,
  nickname: nickname,
);

// Periodic updates (every 5 seconds)
Timer.periodic(Duration(seconds: 5), (timer) async {
  await FirebaseService.saveLocation(...);
});
```

## Testing

### Verify Setup:

1. Run the app: `flutter run`
2. Enable location sharing with a nickname
3. Check Firebase Console → Firestore Database
4. You should see a document in `locations` collection
5. Document should update every 5 seconds

### Query Locations:

You can query all shared locations:

```dart
Stream<QuerySnapshot> locations = FirebaseService.getSharedLocations();
locations.listen((snapshot) {
  for (var doc in snapshot.docs) {
    print('${doc['nickname']}: ${doc['latitude']}, ${doc['longitude']}');
  }
});
```

## Troubleshooting

### Common Issues:

1. **"Firebase not initialized"**
   - Ensure `Firebase.initializeApp()` is called in `main()`
   - Check that `google-services.json` is in correct location

2. **"Permission denied"**
   - Check Firestore security rules
   - Verify app is registered in Firebase Console

3. **"Location not updating"**
   - Check internet connection
   - Verify location permissions are granted
   - Check Firebase Console for errors

4. **"Package name mismatch"**
   - Verify package name in `android/app/build.gradle.kts` matches Firebase Console

## Production Checklist

Before deploying to production:

- [ ] Update Firestore security rules with proper authentication
- [ ] Enable Firebase Authentication (if using auth-based rules)
- [ ] Set up proper error handling and logging
- [ ] Configure Firebase App Check for additional security
- [ ] Set up monitoring and alerts in Firebase Console
- [ ] Review and optimize Firestore indexes
- [ ] Test location updates on real devices
- [ ] Monitor Firebase usage and costs

## Additional Resources

- [Firebase Documentation](https://firebase.google.com/docs)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Cloud Firestore Documentation](https://firebase.google.com/docs/firestore)

