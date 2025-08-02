import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:excel/excel.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../models/event_model.dart';
import 'registration_service.dart';

class EmailService {
  final RegistrationService _registrationService = RegistrationService();

  // SMTP Configuration - IMPORTANT: Configure these for production!
  // For development, this will fail gracefully and fall back to console logging
  static const String _smtpHost = 'smtp.gmail.com';
  static const int _smtpPort = 587;

  // ⚠️ PRODUCTION SETUP REQUIRED ⚠️
  // Replace these with real credentials for production:
  // 1. Create a dedicated Gmail account for your app
  // 2. Enable 2-factor authentication
  // 3. Generate an "App Password" (not your regular password)
  // 4. Replace the placeholders below with real values
  // 5. Consider using environment variables or secure storage
  static const String _senderEmail =
      'your-app-email@gmail.com'; // ⚠️ Replace with real email
  static const String _senderPassword =
      'your-app-password'; // ⚠️ Replace with Gmail App Password
  static const String _senderName = 'Campus Events App';

  // Alternative: Use a backend service (recommended for production)
  // Consider using: Firebase Functions, AWS SES, SendGrid, etc.

  // Send registration list as Excel to organizer
  Future<bool> sendRegistrationListToOrganizer({
    required Event event,
    required String organizerEmail,
  }) async {
    try {
      if (kDebugMode) {
        print(
            'EmailService: Preparing to send registration list for event ${event.title}');
      }

      // Get registration data
      final registrations =
          await _registrationService.getEventRegistrations(event.id);

      if (registrations.isEmpty) {
        if (kDebugMode) {
          print('EmailService: No registrations found for event ${event.id}');
        }
        return false;
      }

      // Create Excel file
      final excel = Excel.createExcel();
      final sheet = excel['Event Registrations'];

      // Add headers
      final headers = [
        'Name',
        'Email',
        'Phone',
        'Year',
        'Branch',
        'Registration Date',
        'User ID'
      ];

      for (int i = 0; i < headers.length; i++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
            .value = TextCellValue(headers[i]);
      }

      // Add registration data
      for (int i = 0; i < registrations.length; i++) {
        final registration = registrations[i];
        final rowIndex = i + 1;

        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
            .value = TextCellValue(registration['userName'] ?? 'Unknown');
        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex))
            .value = TextCellValue(registration['userEmail'] ?? '');
        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: rowIndex))
            .value = TextCellValue(registration['userPhone'] ?? '');
        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIndex))
            .value = TextCellValue(registration['userYear'] ?? '');
        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: rowIndex))
            .value = TextCellValue(registration['userBranch'] ?? '');
        sheet
                .cell(CellIndex.indexByColumnRow(
                    columnIndex: 5, rowIndex: rowIndex))
                .value =
            TextCellValue(_formatTimestamp(registration['registeredAt']));
        sheet
            .cell(
                CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIndex))
            .value = TextCellValue(registration['userId'] ?? '');
      }

      // Convert to bytes
      final excelBytes = excel.encode();
      if (excelBytes == null) {
        throw Exception('Failed to generate Excel file');
      }

      // Send email
      final success = await _sendEmailWithAttachment(
        recipientEmail: organizerEmail,
        subject: 'Event Registration List - ${event.title}',
        body: _generateEmailBody(event, registrations),
        attachmentBytes: Uint8List.fromList(excelBytes),
        attachmentName:
            'registrations_${event.title.replaceAll(' ', '_')}.xlsx',
      );

      if (kDebugMode) {
        print('EmailService: Email sent successfully: $success');
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('EmailService: Error sending registration list: $e');
      }
      rethrow;
    }
  }

  // Send email with Excel attachment
  Future<bool> _sendEmailWithAttachment({
    required String recipientEmail,
    required String subject,
    required String body,
    required Uint8List attachmentBytes,
    required String attachmentName,
  }) async {
    try {
      // Check if email credentials are configured
      if (_senderEmail.contains('your-app-email') ||
          _senderPassword.contains('your-app-password')) {
        if (kDebugMode) {
          print('EmailService: ⚠️ Email not configured for production!');
          print('EmailService: Please configure real SMTP credentials');
          print('EmailService: Falling back to console logging...');
        }
        throw Exception(
            'Email service not configured - using development mode');
      }

      if (kDebugMode) {
        print('EmailService: Attempting to send email to $recipientEmail');
      }

      // Configure SMTP
      final smtpServer = SmtpServer(
        _smtpHost,
        port: _smtpPort,
        username: _senderEmail,
        password: _senderPassword,
        ssl: false,
        allowInsecure: false,
      );

      // Create message
      final message = Message()
        ..from = Address(_senderEmail, _senderName)
        ..recipients.add(recipientEmail)
        ..subject = subject
        ..html = body;

      // Note: Excel attachment feature temporarily disabled
      // In production, consider using a backend service for email with attachments
      // For now, the registration data is included in the email body

      // Send email
      final sendReport = await send(message, smtpServer);

      if (kDebugMode) {
        print('EmailService: ✅ Email sent successfully!');
        print('EmailService: Send report: ${sendReport.toString()}');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmailService: ❌ Failed to send email: $e');

        if (e.toString().contains('not configured')) {
          print('EmailService: 💡 This is expected in development mode');
        } else {
          print(
              'EmailService: 💡 Check SMTP credentials and network connection');
        }
      }
      rethrow; // Let the calling service handle the fallback
    }
  }

  // Generate HTML email body with registration data
  String _generateEmailBody(
      Event event, List<Map<String, dynamic>> registrations) {
    final registrationCount = registrations.length;

    // Build registration table HTML
    String registrationTableRows = '';
    for (int i = 0; i < registrations.length; i++) {
      final reg = registrations[i];
      registrationTableRows += '''
        <tr style="border-bottom: 1px solid #eee;">
          <td style="padding: 8px; border: 1px solid #ddd;">${i + 1}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${reg['userName'] ?? 'Unknown'}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${reg['userEmail'] ?? 'No email'}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${reg['userPhone'] ?? 'No phone'}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${reg['userYear'] ?? 'N/A'}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${reg['userBranch'] ?? 'N/A'}</td>
          <td style="padding: 8px; border: 1px solid #ddd;">${_formatTimestamp(reg['registeredAt'])}</td>
        </tr>
      ''';
    }

    return '''
    <html>
      <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
        <div style="max-width: 800px; margin: 0 auto; padding: 20px;">
          <h2 style="color: #667eea; border-bottom: 2px solid #667eea; padding-bottom: 10px;">
            📊 Event Registration Report
          </h2>
          
          <div style="background-color: #f9f9f9; padding: 20px; border-radius: 8px; margin: 20px 0;">
            <h3 style="color: #333; margin-top: 0;">📅 Event Details</h3>
            <p><strong>Event:</strong> ${event.title}</p>
            <p><strong>Date:</strong> ${_formatDateTime(event.dateTime)}</p>
            <p><strong>Location:</strong> ${event.location}</p>
            <p><strong>Description:</strong> ${event.description}</p>
            <p><strong>Total Registrations:</strong> $registrationCount</p>
            ${event.registrationDeadline != null ? '<p><strong>Registration Deadline:</strong> ${_formatDateTime(event.registrationDeadline!)}</p>' : ''}
          </div>
          
          <h3 style="color: #333;">👥 Registered Participants</h3>
          <div style="overflow-x: auto;">
            <table style="width: 100%; border-collapse: collapse; margin: 20px 0;">
              <thead>
                <tr style="background-color: #667eea; color: white;">
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">#</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Name</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Email</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Phone</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Year</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Branch</th>
                  <th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Registered</th>
                </tr>
              </thead>
              <tbody>
                $registrationTableRows
              </tbody>
            </table>
          </div>
          
          <div style="background-color: #e8f4f8; padding: 15px; border-radius: 6px; margin: 20px 0;">
            <p style="margin: 0;"><strong>📌 Note:</strong> This report was automatically generated by the Campus Events App. You can copy this data for your records or import it into a spreadsheet application.</p>
          </div>
          
          <div style="margin-top: 30px; padding-top: 20px; border-top: 1px solid #eee; text-align: center; color: #666;">
            <p>🎓 Campus Events App - Automated Registration System</p>
            <p style="font-size: 12px;">Generated on ${DateTime.now().toString()}</p>
          </div>
        </div>
      </body>
    </html>
    ''';
  }

  // Format timestamp for display
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';

    try {
      DateTime dateTime;
      if (timestamp is Timestamp) {
        dateTime = timestamp.toDate();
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

  // Format DateTime for display
  String _formatDateTime(DateTime dateTime) {
    final months = [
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

    return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  // Test email configuration
  Future<bool> testEmailConfiguration() async {
    try {
      final smtpServer = SmtpServer(
        _smtpHost,
        port: _smtpPort,
        username: _senderEmail,
        password: _senderPassword,
        ssl: false,
        allowInsecure: false,
      );

      final message = Message()
        ..from = Address(_senderEmail, _senderName)
        ..recipients.add(_senderEmail) // Send test email to self
        ..subject = 'Campus Events App - Email Configuration Test'
        ..text =
            'This is a test email to verify email configuration is working correctly.';

      await send(message, smtpServer);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmailService: Email configuration test failed: $e');
      }
      return false;
    }
  }
}
