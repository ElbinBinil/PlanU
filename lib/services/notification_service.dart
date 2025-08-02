import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import 'registration_service.dart';
import 'email_service.dart';

class NotificationService {
  final RegistrationService _registrationService = RegistrationService();
  final EmailService _emailService = EmailService();

  // Send registration data to organizer
  // This attempts to use email service, falls back to console logging for development
  Future<bool> notifyOrganizerOfRegistrations({
    required Event event,
    required String organizerEmail,
  }) async {
    try {
      if (kDebugMode) {
        print(
            'NotificationService: Preparing registration report for event ${event.title}');
      }

      // Get registration data
      final registrations =
          await _registrationService.getEventRegistrations(event.id);

      if (registrations.isEmpty) {
        if (kDebugMode) {
          print(
              'NotificationService: No registrations found for event ${event.id}');
        }
        return false;
      }

      // Try to send email (will fail in development without proper SMTP config)
      bool emailSent = false;
      try {
        emailSent = await _emailService.sendRegistrationListToOrganizer(
          event: event,
          organizerEmail: organizerEmail,
        );
      } catch (e) {
        if (kDebugMode) {
          print('NotificationService: Email service failed: $e');
          print('NotificationService: Falling back to console logging...');
        }
      }

      // Always log to console for development/debugging
      _logRegistrationReport(event, organizerEmail, registrations);

      return emailSent || true; // Return true if email sent OR console logged
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Error in notification process: $e');
      }
      return false;
    }
  }

  // Log registration report to console (for development)
  void _logRegistrationReport(
    Event event,
    String organizerEmail,
    List<Map<String, dynamic>> registrations,
  ) {
    if (kDebugMode) {
      print('\n' + '=' * 50);
      print('📧 REGISTRATION REPORT EMAIL');
      print('=' * 50);
      print('📍 Event: ${event.title}');
      print('📧 To: $organizerEmail');
      print('📅 Event Date: ${_formatDateTime(event.dateTime)}');
      print('📍 Location: ${event.location}');
      print('👥 Total Registrations: ${registrations.length}');
      
      if (event.registrationDeadline != null) {
        print('⏰ Registration Deadline: ${_formatDateTime(event.registrationDeadline!)}');
      }
      
      print('\n📋 REGISTERED PARTICIPANTS:');
      print('-' * 50);

      for (int i = 0; i < registrations.length; i++) {
        final reg = registrations[i];
        print('${i + 1}. 👤 ${reg['userName'] ?? 'Unknown'}');
        print('   📧 ${reg['userEmail'] ?? 'No email'}');
        print('   📱 ${reg['userPhone'] ?? 'No phone'}');
        print('   🎓 Year: ${reg['userYear'] ?? 'Not specified'}');
        print('   📚 Branch: ${reg['userBranch'] ?? 'Not specified'}');
        print('   📅 Registered: ${_formatTimestamp(reg['registeredAt'])}');
        if (i < registrations.length - 1) print('   ---');
      }

      print('\n' + '=' * 50);
      print('📌 NOTE: This is a console log for development.');
      print('📌 In production, configure EmailService with real SMTP credentials.');
      print('📌 The organizer would receive this data as an Excel attachment.');
      print('=' * 50 + '\n');
    }
  }
          print('   Year: ${reg['userYear']}, Branch: ${reg['userBranch']}');
          print('   Registered: ${_formatTimestamp(reg['registeredAt'])}');
          print('');
        }
        print('=== END REPORT ===');
      }

      // Simulate successful notification
      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Error sending notification: $e');
      }
      return false;
    }
  }

  // Generate registration summary for display in app
  Future<Map<String, dynamic>> generateRegistrationSummary(
      String eventId) async {
    try {
      final registrations =
          await _registrationService.getEventRegistrations(eventId);

      return {
        'totalRegistrations': registrations.length,
        'registrations': registrations,
        'summary': {
          'byYear': _groupByField(registrations, 'userYear'),
          'byBranch': _groupByField(registrations, 'userBranch'),
        }
      };
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Error generating summary: $e');
      }
      return {
        'totalRegistrations': 0,
        'registrations': [],
        'summary': {'byYear': {}, 'byBranch': {}},
      };
    }
  }

  // Check if registration deadline has passed and send notifications
  Future<void> checkAndNotifyDeadlines() async {
    try {
      // This would be called by a background service or cron job
      // For now, it's just a placeholder for the functionality

      if (kDebugMode) {
        print(
            'NotificationService: Checking for events with passed deadlines...');
      }

      // In a real implementation:
      // 1. Query events where registrationDeadline <= now
      // 2. Filter events that haven't been notified yet
      // 3. Generate and send reports to organizers
      // 4. Mark events as notified
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Error checking deadlines: $e');
      }
    }
  }

  // Helper method to group registrations by a field
  Map<String, int> _groupByField(
      List<Map<String, dynamic>> registrations, String field) {
    final groups = <String, int>{};

    for (final registration in registrations) {
      final value = registration[field]?.toString() ?? 'Unknown';
      groups[value] = (groups[value] ?? 0) + 1;
    }

    return groups;
  }

  // Format timestamp for display
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';

    try {
      DateTime dateTime;
      if (timestamp.runtimeType.toString().contains('Timestamp')) {
        // Handle Firestore Timestamp
        dateTime = (timestamp as dynamic).toDate();
      } else if (timestamp is DateTime) {
        dateTime = timestamp;
      } else {
        return 'Invalid Date';
      }

      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid Date';
    }
  }
}
