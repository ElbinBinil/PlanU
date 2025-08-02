import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';

class CacheService {
  static const String _eventsKey = 'cached_events';
  static const String _userRoleKey = 'cached_user_role';
  static const String _lastFetchKey = 'last_fetch_timestamp';
  static const String _eventsHashKey = 'events_hash';

  // Cache duration - events cached for 5 minutes
  static const Duration _cacheDuration = Duration(minutes: 5);

  static CacheService? _instance;
  static CacheService get instance => _instance ??= CacheService._();
  CacheService._();

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Cache events with timestamp and hash for change detection
  Future<void> cacheEvents(List<Event> events) async {
    await initialize();
    try {
      final eventsJson =
          events.map((e) => e.toFirestore()..['id'] = e.id).toList();
      final eventsString = jsonEncode(eventsJson);
      final eventsHash = eventsString.hashCode.toString();

      await _prefs!.setString(_eventsKey, eventsString);
      await _prefs!.setString(_eventsHashKey, eventsHash);
      await _prefs!
          .setInt(_lastFetchKey, DateTime.now().millisecondsSinceEpoch);

      if (kDebugMode) {
        print('CacheService: Cached ${events.length} events');
      }
    } catch (e) {
      if (kDebugMode) {
        print('CacheService: Error caching events: $e');
      }
    }
  }

  // Get cached events if they're still valid
  Future<List<Event>?> getCachedEvents() async {
    await initialize();
    try {
      final lastFetch = _prefs!.getInt(_lastFetchKey);
      if (lastFetch == null) return null;

      final lastFetchTime = DateTime.fromMillisecondsSinceEpoch(lastFetch);
      final now = DateTime.now();

      // Check if cache is expired
      if (now.difference(lastFetchTime) > _cacheDuration) {
        if (kDebugMode) {
          print(
              'CacheService: Cache expired, age: ${now.difference(lastFetchTime)}');
        }
        return null;
      }

      final eventsString = _prefs!.getString(_eventsKey);
      if (eventsString == null) return null;

      final eventsJson = jsonDecode(eventsString) as List;
      final events = eventsJson.map((eventData) {
        final id = eventData['id'] as String;
        eventData.remove('id');
        return Event.fromFirestore(id, eventData as Map<String, dynamic>);
      }).toList();

      if (kDebugMode) {
        print('CacheService: Loaded ${events.length} events from cache');
      }
      return events;
    } catch (e) {
      if (kDebugMode) {
        print('CacheService: Error loading cached events: $e');
      }
      return null;
    }
  }

  // Check if cached data has changed by comparing hash
  Future<bool> hasEventsChanged(List<Event> newEvents) async {
    await initialize();
    try {
      final cachedHash = _prefs!.getString(_eventsHashKey);
      if (cachedHash == null) return true;

      final newEventsJson =
          newEvents.map((e) => e.toFirestore()..['id'] = e.id).toList();
      final newEventsString = jsonEncode(newEventsJson);
      final newHash = newEventsString.hashCode.toString();

      return cachedHash != newHash;
    } catch (e) {
      return true;
    }
  }

  // Cache user role
  Future<void> cacheUserRole(UserRole role) async {
    await initialize();
    await _prefs!.setString(_userRoleKey, role.name);
    if (kDebugMode) {
      print('CacheService: Cached user role: $role');
    }
  }

  // Get cached user role
  Future<UserRole?> getCachedUserRole() async {
    await initialize();
    try {
      final roleString = _prefs!.getString(_userRoleKey);
      if (roleString == null) return null;

      final role = UserRole.values.firstWhere(
        (r) => r.name == roleString,
        orElse: () => UserRole.student,
      );

      if (kDebugMode) {
        print('CacheService: Loaded cached user role: $role');
      }
      return role;
    } catch (e) {
      if (kDebugMode) {
        print('CacheService: Error loading cached user role: $e');
      }
      return null;
    }
  }

  // Clear all cache
  Future<void> clearCache() async {
    await initialize();
    await _prefs!.remove(_eventsKey);
    await _prefs!.remove(_userRoleKey);
    await _prefs!.remove(_lastFetchKey);
    await _prefs!.remove(_eventsHashKey);
    if (kDebugMode) {
      print('CacheService: Cache cleared');
    }
  }

  // Clear only events cache (keep user role)
  Future<void> clearEventsCache() async {
    await initialize();
    await _prefs!.remove(_eventsKey);
    await _prefs!.remove(_lastFetchKey);
    await _prefs!.remove(_eventsHashKey);
    if (kDebugMode) {
      print('CacheService: Events cache cleared');
    }
  }

  // Check if we should refresh data
  Future<bool> shouldRefreshEvents() async {
    await initialize();
    final lastFetch = _prefs!.getInt(_lastFetchKey);
    if (lastFetch == null) return true;

    final lastFetchTime = DateTime.fromMillisecondsSinceEpoch(lastFetch);
    final now = DateTime.now();
    return now.difference(lastFetchTime) > _cacheDuration;
  }
}
