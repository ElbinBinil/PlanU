import 'dart:convert';
import 'package:http/http.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:googleapis_auth/auth_io.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/event_model.dart';

class CalendarService {
  static final CalendarService _instance = CalendarService._internal();
  factory CalendarService() => _instance;
  CalendarService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/calendar',
    ],
  );

  // Add event to Google Calendar
  Future<bool> addEventToGoogleCalendar(Event event) async {
    try {
      print('Starting Google Calendar integration...');

      // Get current Google Sign-In account
      GoogleSignInAccount? googleUser = _googleSignIn.currentUser;

      if (googleUser == null) {
        print('No current Google user, attempting sign-in...');
        // Try to sign in silently first
        googleUser = await _googleSignIn.signInSilently();

        if (googleUser == null) {
          print('Silent sign-in failed, prompting user...');
          // If silent sign-in fails, prompt user to sign in
          googleUser = await _googleSignIn.signIn();
        }
      }

      if (googleUser == null) {
        print('User cancelled Google Sign-In');
        return false;
      }

      print('Google user authenticated: ${googleUser.email}');

      // Get authentication headers
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.accessToken == null) {
        print('Failed to get access token');
        return false;
      }

      print('Access token obtained, creating authenticated client...');

      // Create authenticated client with UTC expiry time
      final expiryTime = DateTime.now().toUtc().add(Duration(hours: 1));
      final authClient = AuthenticatedClient(
        AccessCredentials(
          AccessToken('Bearer', googleAuth.accessToken!, expiryTime),
          null,
          ['https://www.googleapis.com/auth/calendar'],
        ),
      );

      print('Creating Calendar API instance...');
      // Create Calendar API instance
      final calendarApi = calendar.CalendarApi(authClient);

      // Create calendar event with UTC times
      final startTimeUtc = event.dateTime.toUtc();
      final endTimeUtc = event.dateTime.add(Duration(hours: 2)).toUtc();

      print('Event times - Start: $startTimeUtc, End: $endTimeUtc');

      final calendarEvent = calendar.Event()
        ..summary = event.title
        ..description = event.description
        ..location = event.location
        ..start = calendar.EventDateTime()
        ..end = calendar.EventDateTime();

      // Set start time
      calendarEvent.start!.dateTime = startTimeUtc;
      calendarEvent.start!.timeZone = 'UTC';

      // Set end time (default to 2 hours after start)
      calendarEvent.end!.dateTime = endTimeUtc;
      calendarEvent.end!.timeZone = 'UTC';

      print('Adding event to calendar...');
      // Add event to primary calendar
      await calendarApi.events.insert(calendarEvent, 'primary');

      print('Event successfully added to Google Calendar');
      return true;
    } catch (e) {
      print('Error adding event to Google Calendar: $e');
      return false;
    }
  }

  // Alternative method: Open Google Calendar with pre-filled event data
  Future<bool> openGoogleCalendarWithEvent(Event event) async {
    try {
      final startTime = event.dateTime
              .toUtc()
              .toIso8601String()
              .replaceAll('-', '')
              .replaceAll(':', '')
              .split('.')[0] +
          'Z';
      final endTime = event.dateTime
              .add(Duration(hours: 2))
              .toUtc()
              .toIso8601String()
              .replaceAll('-', '')
              .replaceAll(':', '')
              .split('.')[0] +
          'Z';

      // Try multiple URL approaches with better error handling
      bool success = await _tryGoogleCalendarWeb(event, startTime, endTime);

      if (!success) {
        success = await _tryCalendarIntent(event);
      }

      // If both fail, provide fallback information
      if (!success) {
        print(
            'All calendar launch methods failed. Providing fallback information.');
        // Don't return false here - let the calling method handle showing event details
        return false;
      }

      return success;
    } catch (e) {
      print('Error opening Google Calendar: $e');
      return false;
    }
  }

  // Try Google Calendar web interface
  Future<bool> _tryGoogleCalendarWeb(
      Event event, String startTime, String endTime) async {
    try {
      final calendarUrl = Uri(
        scheme: 'https',
        host: 'calendar.google.com',
        path: '/calendar/render',
        queryParameters: {
          'action': 'TEMPLATE',
          'text': event.title,
          'details': event.description,
          'location': event.location,
          'dates': '$startTime/$endTime',
        },
      );

      // Try different launch modes
      bool launched = false;

      // First try with external application
      try {
        if (await canLaunchUrl(calendarUrl)) {
          await launchUrl(calendarUrl, mode: LaunchMode.externalApplication);
          launched = true;
        }
      } catch (e) {
        print('External application launch failed: $e');
      }

      // If external app fails, try with in-app browser
      if (!launched) {
        try {
          if (await canLaunchUrl(calendarUrl)) {
            await launchUrl(calendarUrl, mode: LaunchMode.inAppBrowserView);
            launched = true;
          }
        } catch (e) {
          print('In-app browser launch failed: $e');
        }
      }

      // If both fail, try platform default
      if (!launched) {
        try {
          if (await canLaunchUrl(calendarUrl)) {
            await launchUrl(calendarUrl, mode: LaunchMode.platformDefault);
            launched = true;
          }
        } catch (e) {
          print('Platform default launch failed: $e');
        }
      }

      if (launched) {
        return true;
      } else {
        print('Could not launch calendar URL: $calendarUrl');
        return false;
      }
    } catch (e) {
      print('Error opening Google Calendar: $e');
      return false;
    }
  }

  // Try Android calendar intent
  Future<bool> _tryCalendarIntent(Event event) async {
    try {
      // Create a simpler calendar intent URL for Android
      final startTimeMillis = event.dateTime.millisecondsSinceEpoch;

      // Try opening device's default calendar app with a simple URL
      final calendarAppUrl =
          Uri.parse('content://com.android.calendar/time/$startTimeMillis');

      if (await canLaunchUrl(calendarAppUrl)) {
        await launchUrl(calendarAppUrl);
        return true;
      }

      // Fallback: try a generic calendar URL
      final fallbackUrl = Uri.parse('https://calendar.google.com/');

      if (await canLaunchUrl(fallbackUrl)) {
        await launchUrl(fallbackUrl, mode: LaunchMode.inAppBrowserView);
        return true;
      }

      return false;
    } catch (e) {
      print('Error with calendar intent: $e');
      return false;
    }
  }

  // Check if user has granted calendar permissions
  Future<bool> hasCalendarPermissions() async {
    try {
      final GoogleSignInAccount? googleUser = _googleSignIn.currentUser;
      if (googleUser == null) return false;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      return googleAuth.accessToken != null;
    } catch (e) {
      print('Error checking calendar permissions: $e');
      return false;
    }
  }

  // Request calendar permissions
  Future<bool> requestCalendarPermissions() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      return googleUser != null;
    } catch (e) {
      print('Error requesting calendar permissions: $e');
      return false;
    }
  }

  // Sign out from Google Sign-In
  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }

  // Generate calendar event text for manual copying
  String generateCalendarEventText(Event event) {
    final startTime = event.dateTime;
    final endTime = event.dateTime.add(Duration(hours: 2));

    return '''
CALENDAR EVENT
==============

Title: ${event.title}

Description: ${event.description}

Date: ${_formatDate(startTime)}
Start Time: ${_formatTime(startTime)}
End Time: ${_formatTime(endTime)}

Location: ${event.location}

Category: ${event.category.toString().split('.').last}

INSTRUCTIONS:
1. Copy this information
2. Open your calendar app
3. Create a new event
4. Fill in the details above
5. Save the event

Google Calendar Web: https://calendar.google.com/
''';
  }

  String _formatDate(DateTime dateTime) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}

// Helper class for authenticated HTTP client
class AuthenticatedClient extends BaseClient {
  final AccessCredentials _credentials;
  final Client _client = Client();

  AuthenticatedClient(this._credentials);

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    request.headers['Authorization'] =
        'Bearer ${_credentials.accessToken.data}';
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
  }
}
