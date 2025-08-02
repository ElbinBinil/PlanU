import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import 'cache_service.dart';

class OptimizedEventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CacheService _cache = CacheService.instance;

  // Collection references
  CollectionReference get _eventsCollection => _firestore.collection('events');
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Track listeners to avoid multiple subscriptions
  bool _hasActiveListener = false;
  UserRole? _cachedUserRole;
  DateTime? _lastUserRoleCheck;
  static const Duration _userRoleCacheDuration = Duration(minutes: 30);

  // Get current user's role with caching and minimal reads
  Future<UserRole> getCurrentUserRole({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      if (kDebugMode)
        print('OptimizedEventService: No authenticated user found');
      return UserRole.student;
    }

    // Check if we have a recent cached role
    if (!forceRefresh &&
        _cachedUserRole != null &&
        _lastUserRoleCheck != null &&
        DateTime.now().difference(_lastUserRoleCheck!) <
            _userRoleCacheDuration) {
      if (kDebugMode)
        print(
            'OptimizedEventService: Using memory cached role: $_cachedUserRole');
      return _cachedUserRole!;
    }

    // Try to get from persistent cache first
    if (!forceRefresh) {
      final cachedRole = await _cache.getCachedUserRole();
      if (cachedRole != null) {
        _cachedUserRole = cachedRole;
        _lastUserRoleCheck = DateTime.now();
        if (kDebugMode)
          print(
              'OptimizedEventService: Using persistent cached role: $cachedRole');
        return cachedRole;
      }
    }

    try {
      if (kDebugMode)
        print(
            'OptimizedEventService: Fetching role from Firestore for user: ${user.email}');

      final userDoc = await _usersCollection.doc(user.uid).get(
            const GetOptions(
                source: Source.server), // Ensure fresh data for role checks
          );

      UserRole role = UserRole.student;
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        final roleString = userData['role'] ?? 'student';
        if (kDebugMode)
          print('OptimizedEventService: User role from Firestore: $roleString');

        role = UserRole.values.firstWhere(
          (r) => r.name == roleString,
          orElse: () => UserRole.student,
        );
      } else {
        if (kDebugMode)
          print('OptimizedEventService: User document does not exist');
      }

      // Cache the role
      _cachedUserRole = role;
      _lastUserRoleCheck = DateTime.now();
      await _cache.cacheUserRole(role);

      if (kDebugMode) print('OptimizedEventService: Cached role: $role');
      return role;
    } catch (e) {
      if (kDebugMode)
        print('OptimizedEventService: Error getting user role: $e');

      // Fallback to cached role if available
      final cachedRole = await _cache.getCachedUserRole();
      return cachedRole ?? UserRole.student;
    }
  }

  // Check if current user is admin with caching
  Future<bool> isCurrentUserAdmin({bool forceRefresh = false}) async {
    final role = await getCurrentUserRole(forceRefresh: forceRefresh);
    return role == UserRole.admin;
  }

  // Create new event with optimized writes
  Future<String?> createEvent(Event event) async {
    try {
      if (kDebugMode)
        print('OptimizedEventService: Starting event creation...');

      final user = _auth.currentUser;
      if (user == null) {
        if (kDebugMode) print('OptimizedEventService: User not authenticated');
        throw Exception('User not authenticated');
      }

      // Check admin status with cache
      if (!await isCurrentUserAdmin()) {
        throw Exception('Only administrators can create events');
      }

      // Prepare event data with metadata
      final eventData = event.toFirestore();
      eventData['createdBy'] = user.uid;
      eventData['createdAt'] = FieldValue.serverTimestamp();
      eventData['updatedAt'] = FieldValue.serverTimestamp();

      // Use batch write for better performance and atomicity
      final batch = _firestore.batch();
      final docRef = _eventsCollection.doc();
      batch.set(docRef, eventData);

      await batch.commit();

      // Clear events cache to force refresh
      await _cache.clearEventsCache();

      if (kDebugMode)
        print(
            'OptimizedEventService: Event created successfully with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      if (kDebugMode) print('OptimizedEventService: Error creating event: $e');
      rethrow;
    }
  }

  // Update event with optimized writes
  Future<void> updateEvent(String eventId, Event event) async {
    try {
      if (!await isCurrentUserAdmin()) {
        throw Exception('Only administrators can update events');
      }

      final eventData = event.toFirestore();
      eventData['updatedAt'] = FieldValue.serverTimestamp();

      // Use batch write for consistency
      final batch = _firestore.batch();
      batch.update(_eventsCollection.doc(eventId), eventData);
      await batch.commit();

      // Clear events cache to force refresh
      await _cache.clearEventsCache();

      if (kDebugMode)
        print('OptimizedEventService: Event updated successfully');
    } catch (e) {
      if (kDebugMode) print('OptimizedEventService: Error updating event: $e');
      rethrow;
    }
  }

  // Delete event with optimized writes
  Future<void> deleteEvent(String eventId) async {
    try {
      if (!await isCurrentUserAdmin()) {
        throw Exception('Only administrators can delete events');
      }

      // Use batch write for consistency
      final batch = _firestore.batch();
      batch.delete(_eventsCollection.doc(eventId));
      await batch.commit();

      // Clear events cache to force refresh
      await _cache.clearEventsCache();

      if (kDebugMode)
        print('OptimizedEventService: Event deleted successfully');
    } catch (e) {
      if (kDebugMode) print('OptimizedEventService: Error deleting event: $e');
      rethrow;
    }
  }

  // Get all events with smart caching and minimal reads
  Stream<List<Event>> getEvents() async* {
    // First, try to get cached data
    try {
      final cachedEvents = await _getEventsWithCache();
      if (cachedEvents.isNotEmpty) {
        // Yield cached data immediately
        yield cachedEvents;
        if (kDebugMode)
          print(
              'OptimizedEventService: Returned ${cachedEvents.length} cached events');
      }
    } catch (e) {
      if (kDebugMode)
        print('OptimizedEventService: Error getting cached events: $e');
    }

    // Set up real-time listener for live updates
    if (!_hasActiveListener) {
      _hasActiveListener = true;
      if (kDebugMode)
        print('OptimizedEventService: Setting up real-time listener');
    }

    // Listen to Firestore updates
    await for (final snapshot in _eventsCollection
        .orderBy('dateTime', descending: false)
        .snapshots()) {
      try {
        final events = snapshot.docs.map((doc) {
          return Event.fromFirestore(
              doc.id, doc.data() as Map<String, dynamic>);
        }).toList();

        // Cache the new events
        _cache.cacheEvents(events);

        if (kDebugMode)
          print(
              'OptimizedEventService: Real-time update - ${events.length} events');
        yield events;
      } catch (e) {
        if (kDebugMode)
          print('OptimizedEventService: Error processing real-time update: $e');
      }
    }
  }

  // Helper method to get events with cache
  Future<List<Event>> _getEventsWithCache() async {
    try {
      // Try cache first
      final cachedEvents = await _cache.getCachedEvents();
      if (cachedEvents != null && cachedEvents.isNotEmpty) {
        if (kDebugMode)
          print(
              'OptimizedEventService: Using cached events (${cachedEvents.length})');
        return cachedEvents;
      }

      // If no cache, fetch from Firestore
      if (kDebugMode)
        print('OptimizedEventService: No valid cache, fetching from Firestore');
      final snapshot = await _eventsCollection
          .orderBy('dateTime', descending: false)
          .get(const GetOptions(source: Source.server));

      final events = snapshot.docs.map((doc) {
        return Event.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();

      // Cache the fetched data
      await _cache.cacheEvents(events);

      if (kDebugMode)
        print(
            'OptimizedEventService: Fetched and cached ${events.length} events');
      return events;
    } catch (e) {
      if (kDebugMode) print('OptimizedEventService: Error getting events: $e');

      // Fallback to any cached data
      final cachedEvents = await _cache.getCachedEvents();
      return cachedEvents ?? [];
    }
  }

  // Get events for a specific date (use local filtering to avoid reads)
  Stream<List<Event>> getEventsForDate(DateTime date) {
    return getEvents().map((allEvents) {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

      return allEvents.where((event) {
        return event.dateTime
                .isAfter(startOfDay.subtract(const Duration(seconds: 1))) &&
            event.dateTime.isBefore(endOfDay.add(const Duration(seconds: 1)));
      }).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
  }

  // Get events created by current user (use local filtering to avoid reads)
  Stream<List<Event>> getEventsByCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return getEvents().map((allEvents) {
      return allEvents.where((event) => event.createdBy == user.uid).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime.now())
            .compareTo(a.createdAt ?? DateTime.now()));
    });
  }

  // Force refresh data (bypass cache)
  Future<void> refreshEvents() async {
    await _cache.clearEventsCache();
    _hasActiveListener = false; // Reset listener flag
    if (kDebugMode) print('OptimizedEventService: Forced refresh initiated');
  }

  // Dispose method to clean up
  void dispose() {
    _hasActiveListener = false;
    _cachedUserRole = null;
    _lastUserRoleCheck = null;
  }
}
