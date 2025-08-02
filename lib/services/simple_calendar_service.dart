import 'package:flutter/services.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/event_model.dart' as app_models;

class SimpleCalendarService {
  static final SimpleCalendarService _instance =
      SimpleCalendarService._internal();
  factory SimpleCalendarService() => _instance;
  SimpleCalendarService._internal();

  // Add event to device calendar using add_2_calendar package
  Future<bool> addEventToCalendar(app_models.Event event) async {
    try {
      final startTime = event.dateTime;
      final endTime = event.dateTime.add(Duration(hours: 2));

      final calendarEvent = Event(
        title: event.title,
        description: event.description,
        location: event.location,
        startDate: startTime,
        endDate: endTime,
        allDay: false,
      );

      bool success = await Add2Calendar.addEvent2Cal(calendarEvent);
      return success;
    } catch (e) {
      print('Error adding event to calendar: $e');
      return false;
    }
  }

  // Copy event details to clipboard
  Future<void> copyEventToClipboard(app_models.Event event) async {
    try {
      final eventText = generateEventText(event);
      await Clipboard.setData(ClipboardData(text: eventText));
    } catch (e) {
      print('Error copying to clipboard: $e');
    }
  }

  // Generate formatted event text
  String generateEventText(app_models.Event event) {
    final startTime = event.dateTime;
    final endTime = event.dateTime.add(Duration(hours: 2));

    return '''Event: ${event.title}

Description: ${event.description}

Date: ${_formatDate(startTime)}
Start Time: ${_formatTime(startTime)}
End Time: ${_formatTime(endTime)}

Location: ${event.location}

Category: ${event.category.toString().split('.').last}

Instructions:
1. This event info has been copied to your clipboard
2. Open your calendar app
3. Create a new event
4. Paste or fill in the details above
5. Save the event''';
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
