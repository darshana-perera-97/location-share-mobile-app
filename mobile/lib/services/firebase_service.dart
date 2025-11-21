import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _locationsCollection = 'locations';
  static String? _userId;

  // Initialize user ID (using nickname as identifier)
  static Future<void> initializeUserId() async {
    final nickname = await AuthService.getNickname();
    if (nickname != null) {
      _userId = nickname.toLowerCase().replaceAll(' ', '_');
    }
  }

  // Save current location to Firestore
  static Future<bool> saveLocation({
    required double latitude,
    required double longitude,
    required String nickname,
  }) async {
    try {
      if (_userId == null) {
        await initializeUserId();
      }

      if (_userId == null) {
        return false;
      }

      final locationData = {
        'nickname': nickname,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': FieldValue.serverTimestamp(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      // Save/update location in Firestore
      // Using nickname as document ID for easy updates
      await _firestore
          .collection(_locationsCollection)
          .doc(_userId)
          .set(locationData, SetOptions(merge: true));

      return true;
    } catch (e) {
      print('Error saving location to Firebase: $e');
      return false;
    }
  }

  // Update location periodically (includes nickname)
  static Future<bool> updateLocation({
    required double latitude,
    required double longitude,
    required String nickname,
  }) async {
    try {
      if (_userId == null) {
        await initializeUserId();
      }

      if (_userId == null) {
        return false;
      }

      await _firestore
          .collection(_locationsCollection)
          .doc(_userId)
          .update({
        'nickname': nickname,
        'latitude': latitude,
        'longitude': longitude,
        'updatedAt': DateTime.now().toIso8601String(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Error updating location in Firebase: $e');
      return false;
    }
  }

  // Delete location when sharing is disabled
  static Future<bool> deleteLocation() async {
    try {
      if (_userId == null) {
        await initializeUserId();
      }

      if (_userId == null) {
        return false;
      }

      await _firestore
          .collection(_locationsCollection)
          .doc(_userId)
          .delete();

      return true;
    } catch (e) {
      print('Error deleting location from Firebase: $e');
      return false;
    }
  }

  // Get all shared locations
  static Stream<QuerySnapshot> getSharedLocations() {
    return _firestore
        .collection(_locationsCollection)
        .snapshots();
  }

  // Get a specific user's location
  static Future<DocumentSnapshot?> getUserLocation(String userId) async {
    try {
      return await _firestore
          .collection(_locationsCollection)
          .doc(userId)
          .get();
    } catch (e) {
      print('Error getting user location: $e');
      return null;
    }
  }
}

