import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/event_model.dart';

class RegistrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection references
  CollectionReference get _eventsCollection => _firestore.collection('events');
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _registrationsCollection =>
      _firestore.collection('registrations');

  // Register user for an event
  Future<bool> registerForEvent(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be signed in to register for events');
    }

    try {
      // Get event data to check registration status
      final eventDoc = await _eventsCollection.doc(eventId).get();
      if (!eventDoc.exists) {
        throw Exception('Event not found');
      }

      final eventData = eventDoc.data() as Map<String, dynamic>;
      final event = Event.fromFirestore(eventId, eventData);

      // Check if registration is allowed
      if (!event.canRegister) {
        if (!event.registrationEnabled) {
          throw Exception('Registration is not enabled for this event');
        }
        if (!event.isRegistrationOpen) {
          throw Exception('Registration deadline has passed');
        }
        if (event.isRegistrationFull) {
          throw Exception('Event is full. No more registrations allowed.');
        }
      }

      // Check if user is already registered
      if (event.isUserRegistered(user.uid)) {
        throw Exception('You are already registered for this event');
      }

      // Use batch to ensure atomicity
      final batch = _firestore.batch();

      // Update event's registered users list
      final updatedRegisteredUsers = [...event.registeredUsers, user.uid];
      batch.update(_eventsCollection.doc(eventId), {
        'registeredUsers': updatedRegisteredUsers,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Create a registration record for detailed tracking
      final registrationData = {
        'eventId': eventId,
        'userId': user.uid,
        'userEmail': user.email,
        'registeredAt': FieldValue.serverTimestamp(),
        'status': 'registered',
      };

      final registrationDocRef =
          _registrationsCollection.doc('${eventId}_${user.uid}');
      batch.set(registrationDocRef, registrationData);

      // Commit the batch
      await batch.commit();

      if (kDebugMode) {
        print(
            'RegistrationService: User ${user.uid} registered for event $eventId');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('RegistrationService: Error registering for event: $e');
      }
      rethrow;
    }
  }

  // Unregister user from an event
  Future<bool> unregisterFromEvent(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be signed in to unregister from events');
    }

    try {
      // Get event data
      final eventDoc = await _eventsCollection.doc(eventId).get();
      if (!eventDoc.exists) {
        throw Exception('Event not found');
      }

      final eventData = eventDoc.data() as Map<String, dynamic>;
      final event = Event.fromFirestore(eventId, eventData);

      // Check if user is registered
      if (!event.isUserRegistered(user.uid)) {
        throw Exception('You are not registered for this event');
      }

      // Use batch to ensure atomicity
      final batch = _firestore.batch();

      // Remove user from event's registered users list
      final updatedRegisteredUsers =
          event.registeredUsers.where((id) => id != user.uid).toList();
      batch.update(_eventsCollection.doc(eventId), {
        'registeredUsers': updatedRegisteredUsers,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update registration record status
      final registrationDocRef =
          _registrationsCollection.doc('${eventId}_${user.uid}');
      batch.update(registrationDocRef, {
        'status': 'unregistered',
        'unregisteredAt': FieldValue.serverTimestamp(),
      });

      // Commit the batch
      await batch.commit();

      if (kDebugMode) {
        print(
            'RegistrationService: User ${user.uid} unregistered from event $eventId');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('RegistrationService: Error unregistering from event: $e');
      }
      rethrow;
    }
  }

  // Get user's registration status for an event
  Future<bool> isUserRegistered(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final eventDoc = await _eventsCollection.doc(eventId).get();
      if (!eventDoc.exists) return false;

      final eventData = eventDoc.data() as Map<String, dynamic>;
      final event = Event.fromFirestore(eventId, eventData);

      return event.isUserRegistered(user.uid);
    } catch (e) {
      if (kDebugMode) {
        print('RegistrationService: Error checking registration status: $e');
      }
      return false;
    }
  }

  // Get all events user is registered for
  Stream<List<Event>> getUserRegisteredEvents() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _eventsCollection
        .where('registeredUsers', arrayContains: user.uid)
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Get detailed registration information for an event (admin only)
  Future<List<Map<String, dynamic>>> getEventRegistrations(
      String eventId) async {
    try {
      final registrationsSnapshot = await _registrationsCollection
          .where('eventId', isEqualTo: eventId)
          .where('status', isEqualTo: 'registered')
          .get();

      final registrations = <Map<String, dynamic>>[];

      for (final doc in registrationsSnapshot.docs) {
        final registrationData = doc.data() as Map<String, dynamic>;

        // Get user details
        final userDoc =
            await _usersCollection.doc(registrationData['userId']).get();
        final userData =
            userDoc.exists ? userDoc.data() as Map<String, dynamic> : {};

        registrations.add({
          'userId': registrationData['userId'],
          'userEmail': registrationData['userEmail'],
          'registeredAt': registrationData['registeredAt'],
          'userName': userData['name'] ?? 'Unknown',
          'userPhone': userData['phone'] ?? '',
          'userYear': userData['year'] ?? '',
          'userBranch': userData['branch'] ?? '',
        });
      }

      return registrations;
    } catch (e) {
      if (kDebugMode) {
        print('RegistrationService: Error getting event registrations: $e');
      }
      rethrow;
    }
  }

  // Get registration count for an event
  Future<int> getRegistrationCount(String eventId) async {
    try {
      final eventDoc = await _eventsCollection.doc(eventId).get();
      if (!eventDoc.exists) return 0;

      final eventData = eventDoc.data() as Map<String, dynamic>;
      final registeredUsers =
          List<String>.from(eventData['registeredUsers'] ?? []);

      return registeredUsers.length;
    } catch (e) {
      if (kDebugMode) {
        print('RegistrationService: Error getting registration count: $e');
      }
      return 0;
    }
  }
}
