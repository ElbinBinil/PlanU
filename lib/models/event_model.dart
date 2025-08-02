import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum EventCategory {
  academic,
  social,
  sports,
  cultural,
  workshop,
}

class Event {
  final String id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String location;
  final EventCategory category;
  final Color color;
  final IconData icon;
  final String? createdBy; // Admin user who created the event
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // New registration fields
  final String? organizerEmail; // Email of the event organizer
  final bool
      registrationEnabled; // Whether registration is enabled for this event
  final DateTime? registrationDeadline; // When registration closes
  final int? maxRegistrations; // Maximum number of registrations (optional)
  final List<String> registeredUsers; // List of user IDs who registered

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.location,
    required this.category,
    required this.color,
    required this.icon,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.organizerEmail,
    this.registrationEnabled = false,
    this.registrationDeadline,
    this.maxRegistrations,
    this.registeredUsers = const [],
  });

  // Convert Event to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'dateTime': Timestamp.fromDate(dateTime),
      'location': location,
      'category': _categoryToString(category),
      'color': color.value,
      'icon': icon.codePoint,
      'createdBy': createdBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      // New registration fields
      'organizerEmail': organizerEmail,
      'registrationEnabled': registrationEnabled,
      'registrationDeadline': registrationDeadline != null
          ? Timestamp.fromDate(registrationDeadline!)
          : null,
      'maxRegistrations': maxRegistrations,
      'registeredUsers': registeredUsers,
    };
  }

  // Create Event from Firestore document
  factory Event.fromFirestore(String id, Map<String, dynamic> data) {
    return Event(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      dateTime: (data['dateTime'] as Timestamp).toDate(),
      location: data['location'] ?? '',
      category: _stringToCategory(data['category'] ?? 'academic'),
      color: Color(data['color'] ?? 0xFF667eea),
      icon: IconData(data['icon'] ?? Icons.event.codePoint,
          fontFamily: 'MaterialIcons'),
      createdBy: data['createdBy'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      // New registration fields
      organizerEmail: data['organizerEmail'],
      registrationEnabled: data['registrationEnabled'] ?? false,
      registrationDeadline: data['registrationDeadline'] != null
          ? (data['registrationDeadline'] as Timestamp).toDate()
          : null,
      maxRegistrations: data['maxRegistrations'],
      registeredUsers: List<String>.from(data['registeredUsers'] ?? []),
    );
  }

  // Copy with method for updating events
  Event copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dateTime,
    String? location,
    EventCategory? category,
    Color? color,
    IconData? icon,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? organizerEmail,
    bool? registrationEnabled,
    DateTime? registrationDeadline,
    int? maxRegistrations,
    List<String>? registeredUsers,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      category: category ?? this.category,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      organizerEmail: organizerEmail ?? this.organizerEmail,
      registrationEnabled: registrationEnabled ?? this.registrationEnabled,
      registrationDeadline: registrationDeadline ?? this.registrationDeadline,
      maxRegistrations: maxRegistrations ?? this.maxRegistrations,
      registeredUsers: registeredUsers ?? this.registeredUsers,
    );
  }

  // Registration helper methods
  bool get isRegistrationOpen {
    if (!registrationEnabled) return false;
    if (registrationDeadline == null) return true;
    return DateTime.now().isBefore(registrationDeadline!);
  }

  bool get isRegistrationFull {
    if (maxRegistrations == null) return false;
    return registeredUsers.length >= maxRegistrations!;
  }

  bool get canRegister {
    return isRegistrationOpen && !isRegistrationFull;
  }

  bool isUserRegistered(String userId) {
    return registeredUsers.contains(userId);
  }

  int get availableSpots {
    if (maxRegistrations == null) return -1; // Unlimited
    return maxRegistrations! - registeredUsers.length;
  }

  // Helper function to convert EventCategory to String
  static String _categoryToString(EventCategory category) {
    switch (category) {
      case EventCategory.academic:
        return 'academic';
      case EventCategory.social:
        return 'social';
      case EventCategory.sports:
        return 'sports';
      case EventCategory.cultural:
        return 'cultural';
      case EventCategory.workshop:
        return 'workshop';
    }
  }

  // Helper function to convert String to EventCategory
  static EventCategory _stringToCategory(String categoryString) {
    switch (categoryString) {
      case 'academic':
        return EventCategory.academic;
      case 'social':
        return EventCategory.social;
      case 'sports':
        return EventCategory.sports;
      case 'cultural':
        return EventCategory.cultural;
      case 'workshop':
        return EventCategory.workshop;
      default:
        return EventCategory.academic;
    }
  }
}
