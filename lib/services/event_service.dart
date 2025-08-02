import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection references
  CollectionReference get _eventsCollection => _firestore.collection('events');
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Get current user's role
  Future<UserRole> getCurrentUserRole() async {
    final user = _auth.currentUser;
    if (user == null) {
      print('EventService: No authenticated user found');
      return UserRole.student;
    }

    try {
      print('EventService: Checking role for user: ${user.email}');
      final userDoc = await _usersCollection.doc(user.uid).get();
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        final roleString = userData['role'] ?? 'student';
        print('EventService: User role from Firestore: $roleString');

        final role = UserRole.values.firstWhere(
          (r) => r.name == roleString,
          orElse: () => UserRole.student,
        );
        print('EventService: Parsed role: $role');
        return role;
      } else {
        print('EventService: User document does not exist in Firestore');
      }
    } catch (e) {
      print('EventService: Error getting user role: $e');
    }
    return UserRole.student;
  }

  // Check if current user is admin
  Future<bool> isCurrentUserAdmin() async {
    final role = await getCurrentUserRole();
    return role == UserRole.admin;
  }

  // Create new event (Admin only)
  Future<String?> createEvent(Event event) async {
    try {
      print('EventService: Starting event creation...');

      final user = _auth.currentUser;
      if (user == null) {
        print('EventService: User not authenticated');
        throw Exception('User not authenticated');
      }

      print('EventService: Current user: ${user.email}');

      final isAdmin = await isCurrentUserAdmin();
      print('EventService: User is admin: $isAdmin');

      if (!isAdmin) {
        print('EventService: User does not have admin privileges');
        throw Exception('Only administrators can create events');
      }

      print('EventService: Preparing event data...');
      final eventData = event.toFirestore();
      eventData['createdBy'] = user.uid;

      print('EventService: Adding event to Firestore...');
      final docRef = await _eventsCollection.add(eventData);
      print('EventService: Event created successfully with ID: ${docRef.id}');

      return docRef.id;
    } catch (e) {
      print('EventService: Error creating event: $e');
      rethrow;
    }
  }

  // Update event (Admin only)
  Future<void> updateEvent(String eventId, Event event) async {
    try {
      if (!await isCurrentUserAdmin()) {
        throw Exception('Only administrators can update events');
      }

      final eventData = event.toFirestore();
      await _eventsCollection.doc(eventId).update(eventData);
    } catch (e) {
      print('Error updating event: $e');
      rethrow;
    }
  }

  // Delete event (Admin only)
  Future<void> deleteEvent(String eventId) async {
    try {
      if (!await isCurrentUserAdmin()) {
        throw Exception('Only administrators can delete events');
      }

      await _eventsCollection.doc(eventId).delete();
    } catch (e) {
      print('Error deleting event: $e');
      rethrow;
    }
  }

  // Get all events
  Stream<List<Event>> getEvents() {
    return _eventsCollection
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Get events for a specific date
  Stream<List<Event>> getEventsForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    return _eventsCollection
        .where('dateTime',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('dateTime', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('dateTime')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Get events created by current user (Admin only)
  Stream<List<Event>> getEventsByCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _eventsCollection
        .where('createdBy', isEqualTo: user.uid)
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Get single event by ID
  Future<Event?> getEventById(String eventId) async {
    try {
      final doc = await _eventsCollection.doc(eventId).get();
      if (doc.exists) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Error getting event: $e');
      return null;
    }
  }

  // Update user role (Super admin only - you can manually set this in Firestore)
  Future<void> updateUserRole(String userId, UserRole role) async {
    try {
      await _usersCollection.doc(userId).update({
        'role': role.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user role: $e');
      rethrow;
    }
  }

  // Get all users (Admin only)
  Stream<List<AppUser>> getAllUsers() {
    return _usersCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return AppUser.fromFirestore(
            doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }
}
