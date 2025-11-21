# Location Share Mobile App

A Flutter mobile application for sharing real-time locations using Firebase Firestore.

## Features

- 📍 Real-time location tracking
- 🗺️ Interactive map with OpenStreetMap
- 👤 User nickname management
- 🔄 Location sharing toggle
- ☁️ Firebase Firestore integration
- 💾 Automatic location updates every 5 seconds

## Getting Started

### Prerequisites

- Flutter SDK (3.9.2 or higher)
- Android Studio / Xcode (for mobile development)
- Firebase account

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. **Firebase Setup Required**: See [FIREBASE_SETUP.md](FIREBASE_SETUP.md) for detailed Firebase configuration instructions.

### Firebase Configuration

**Important**: Before running the app, you must set up Firebase:

1. Create a Firebase project
2. Add Android/iOS apps
3. Download configuration files
4. Enable Firestore Database
5. Configure security rules

📖 **Complete setup guide**: [FIREBASE_SETUP.md](FIREBASE_SETUP.md)

## Database Structure

The app uses Firebase Firestore with the following structure:

**Collection**: `locations`
- Document ID: User nickname (lowercase)
- Fields: `nickname`, `latitude`, `longitude`, `timestamp`, `updatedAt`

See [FIREBASE_SETUP.md](FIREBASE_SETUP.md) for detailed database schema.

## Running the App

```bash
flutter run
```

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── screens/
│   ├── splash_screen.dart    # Loading screen
│   └── map_screen.dart       # Main map view
└── services/
    ├── auth_service.dart     # Local storage for user data
    └── firebase_service.dart # Firebase operations
```

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Firebase Documentation](https://firebase.google.com/docs)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
