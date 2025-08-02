import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../services/optimized_event_service.dart';

class EventProvider extends ChangeNotifier {
  final OptimizedEventService _eventService = OptimizedEventService();

  List<Event> _events = [];
  List<Event> _selectedDayEvents = [];
  DateTime _selectedDate = DateTime.now();
  int _currentDayIndex = 0;
  bool _isLoading = true; // Start with loading state
  String? _errorMessage;
  UserRole _userRole = UserRole.student;

  List<Event> get events => _events;
  List<Event> get selectedDayEvents => _selectedDayEvents;
  DateTime get selectedDate => _selectedDate;
  int get currentDayIndex => _currentDayIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserRole get userRole => _userRole;
  bool get isAdmin => _userRole == UserRole.admin;

  EventProvider() {
    _initializeProvider();
  }

  Future<void> _initializeProvider() async {
    _isLoading = true;
    notifyListeners();
    
    await _loadUserRole();
    _loadEvents();
  }

  // Load user role with caching
  Future<void> _loadUserRole() async {
    try {
      _userRole = await _eventService.getCurrentUserRole();
      notifyListeners();
    } catch (e) {
      print('Error loading user role: $e');
    }
  }

  // Load events with optimized caching
  void _loadEvents() {
    _eventService.getEvents().listen(
      (events) {
        final hasChanges = _events.length != events.length ||
            !_eventsAreEqual(_events, events);
            
        if (hasChanges) {
          _events = events;
          _updateSelectedDayEvents();
          _errorMessage = null;
          
          // Only set loading to false if we have data
          if (events.isNotEmpty) {
            _isLoading = false;
          }
          
          notifyListeners();
        } else if (_isLoading && events.isNotEmpty) {
          // First load complete
          _isLoading = false;
          notifyListeners();
        }
      },
      onError: (error) {
        _errorMessage = error.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  // Helper method to compare events efficiently
  bool _eventsAreEqual(List<Event> list1, List<Event> list2) {
    if (list1.length != list2.length) return false;
    for (int i = 0; i < list1.length; i++) {
      if (list1[i].id != list2[i].id) return false;
    }
    return true;
  }
        _updateSelectedDayEvents();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _updateSelectedDayEvents() {
    _selectedDayEvents = getEventsForDate(_selectedDate);
  }

  List<Event> getEventsForDate(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _events.where((event) {
      final eventDate = DateTime(
        event.dateTime.year,
        event.dateTime.month,
        event.dateTime.day,
      );
      return eventDate.isAtSameMomentAs(dateOnly);
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<DateTime> getDaysWithEvents() {
    final Set<DateTime> days = {};
    for (final event in _events) {
      final day = DateTime(
        event.dateTime.year,
        event.dateTime.month,
        event.dateTime.day,
      );
      days.add(day);
    }
    return days.toList()..sort();
  }

  void selectDate(DateTime date) {
    _selectedDate = date;
    _updateSelectedDayEvents();
    notifyListeners();
  }

  void updateCurrentDayIndex(int index) {
    _currentDayIndex = index;
    final days = getDaysWithEvents();
    if (index < days.length) {
      selectDate(days[index]);
    }
    notifyListeners();
  }

  // Admin functions
  Future<void> createEvent(Event event) async {
    if (!isAdmin) {
      throw Exception('Only administrators can create events');
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _eventService.createEvent(event);
      // Events will be updated automatically through the stream
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateEvent(String eventId, Event event) async {
    if (!isAdmin) {
      throw Exception('Only administrators can update events');
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _eventService.updateEvent(eventId, event);
      // Events will be updated automatically through the stream
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteEvent(String eventId) async {
    if (!isAdmin) {
      throw Exception('Only administrators can delete events');
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _eventService.deleteEvent(eventId);
      // Events will be updated automatically through the stream
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Refresh events
  Future<void> refreshEvents() async {
    _isLoading = true;
    notifyListeners();

    // The stream will automatically update the events
    await Future.delayed(const Duration(milliseconds: 500));

    _isLoading = false;
    notifyListeners();
  }
}
