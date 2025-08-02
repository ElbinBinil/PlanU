# Google Calendar Integration

## Overview

The app now includes Google Calendar integration that allows users to add events directly to their Google Calendar.

## Features Added

### 1. Calendar Service (`lib/services/calendar_service.dart`)

- **Purpose**: Handles Google Calendar API integration
- **Key Methods**:
  - `addEventToGoogleCalendar(Event event)`: Adds event directly to user's Google Calendar
  - `openGoogleCalendarWithEvent(Event event)`: Opens Google Calendar with pre-filled event data as fallback
  - `hasCalendarPermissions()`: Checks if user has granted calendar permissions
  - `requestCalendarPermissions()`: Requests calendar permissions from user

### 2. Updated Event Detail Screen

- **Add to Calendar Button**: Located in the event detail screen
- **User Experience**:
  - Shows loading dialog while processing
  - Success message when event is added successfully
  - Fallback to opening Google Calendar web interface if API fails
  - Error handling with user-friendly messages

### 3. Enhanced Google Sign-In

- **Calendar Scopes**: Added calendar permissions to Google Sign-In
- **Extended Permissions**: Users now grant access to both email and calendar

## How to Test

### Prerequisites

1. Ensure the app is running on a device/emulator with Google services
2. Have a Google account for testing
3. Internet connection required

### Testing Steps

#### Method 1: Direct API Integration

1. Open the app and sign in with Google
2. Navigate to any event
3. Tap the event to open Event Detail Screen
4. Tap the "Add to Calendar" button
5. If prompted, grant calendar permissions
6. Check your Google Calendar for the added event

#### Method 2: Web Interface Fallback

1. If the direct API fails (due to permissions or other issues)
2. The app will automatically open Google Calendar in browser
3. Event details will be pre-filled
4. User can manually save the event

### Expected Behavior

#### Success Case

- Loading dialog appears briefly
- Green success message: "Event added to Google Calendar successfully!"
- Event appears in user's Google Calendar

#### Fallback Case

- Orange message: "Google Calendar opened. Please save the event manually."
- Browser opens with Google Calendar and pre-filled event data

#### Error Case

- Red error message with specific error details and event information
- "Copy" button to copy event details for manual calendar entry
- User can try again or add event manually to any calendar app

#### Complete Failure Case (Android Emulator/Devices without Calendar Apps)

- **Comprehensive Fallback Dialog**: Shows complete event information in a user-friendly format
- **Selectable Text**: Users can select and copy event details easily
- **Step-by-Step Instructions**: Clear guidance on how to add the event manually
- **Formatted Output**: Professional calendar event format with all necessary details

## Enhanced Error Handling

### URL Launch Failures

The app now handles URL launch failures gracefully with multiple fallback options:

1. **Multiple Launch Modes**: Tries external app → in-app browser → platform default
2. **Comprehensive Fallback Dialog**: When all URL methods fail, shows a professional dialog with:
   - Clear explanation of the issue
   - Complete event details in calendar format
   - Selectable text for easy copying
   - Step-by-step manual instructions
3. **User-Friendly Messages**: Clear feedback about what happened and next steps
4. **Professional Formatting**: Event details formatted like a real calendar invite

### Android Emulator Support

Special handling for Android emulators and devices without proper calendar apps:

- Detects when URL launching completely fails
- Provides comprehensive event information dialog
- Includes manual calendar setup instructions
- Maintains professional user experience even when automated methods fail

## Technical Details

### Dependencies Added

```yaml
dependencies:
  googleapis: ^13.2.0 # Google APIs client library
  googleapis_auth: ^1.6.0 # Authentication for Google APIs
  url_launcher: ^6.2.5 # For opening URLs
  http: ^1.2.0 # HTTP client for API calls
```

### Permissions Required

- `https://www.googleapis.com/auth/calendar`: Full calendar access
- Email scope (already included in existing Google Sign-In)

### Event Mapping

- **Title**: Event title
- **Description**: Event description
- **Location**: Event location
- **Start Time**: Event dateTime
- **End Time**: Event dateTime + 2 hours (default duration)
- **Time Zone**: UTC

## Security Considerations

### User Consent

- Users must explicitly grant calendar permissions
- Permissions are requested only when needed
- Users can revoke permissions through Google account settings

### Data Handling

- No calendar data is stored locally
- Only event details are sent to Google Calendar
- Authentication tokens are handled by Google Sign-In SDK

## Troubleshooting

### Common Issues

#### 1. "User cancelled Google Sign-In"

- **Cause**: User denied calendar permissions
- **Solution**: Try again and grant permissions when prompted

#### 2. "Failed to get access token"

- **Cause**: Authentication issues
- **Solution**: Sign out and sign in again

#### 3. "Could not launch calendar URL" / "component name is null"

- **Cause**: Android URL launcher can't find appropriate app for calendar URLs
- **Solutions**:
  - App automatically tries multiple launch modes (external app → in-app browser → platform default)
  - If all fail, event details are shown in a dialog for manual copying
  - User can copy event details and add manually to any calendar app

#### 4. Calendar permissions not working

- **Cause**: Incomplete Google Sign-In setup
- **Solution**: Check Google Sign-In configuration in Firebase Console

#### 5. URL Launcher Issues on Android

- **Cause**: Some Android devices/emulators don't handle calendar URLs properly
- **Solutions**:
  - The app provides fallback mechanisms
  - Event details can be copied for manual entry
  - Calendar web interface opens in browser as backup

### Debug Tips

1. Check console logs for detailed error messages
2. Verify internet connection
3. Ensure Google Services are properly configured
4. Test on different devices/emulators

## Future Enhancements

### Potential Improvements

1. **Custom Duration**: Allow users to set event duration
2. **Recurring Events**: Support for recurring event patterns
3. **Multiple Calendars**: Let users choose which calendar to add to
4. **Event Updates**: Sync event changes with Google Calendar
5. **Reminders**: Set custom reminder notifications
6. **Offline Queue**: Queue events when offline and sync when online

### UI Improvements

1. Add calendar icon animation during processing
2. Show calendar preview before adding
3. Batch add multiple events
4. Integration with device's native calendar app

## API Limitations

### Google Calendar API Quotas

- Free tier: 1,000,000 requests per day
- Rate limit: 100 requests per second per user
- For production apps, monitor usage and request quota increases if needed

### Scope Limitations

- Current implementation requires full calendar access
- Consider using more restrictive scopes for production

## Production Deployment Notes

### Before Production

1. Set up proper Google Cloud Console project
2. Configure OAuth consent screen
3. Add proper privacy policy
4. Request verification for sensitive scopes
5. Implement proper error analytics
6. Add user feedback mechanisms

### Monitoring

1. Track success/failure rates
2. Monitor API quota usage
3. Collect user feedback on calendar integration
4. Track permission grant rates
