# Firebase Admin Setup Instructions

## Setting up an Admin User

To set up an admin user for your Campus Events app, follow these steps:

### Method 1: Using Firebase Console (Recommended)

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Navigate to Firestore Database
4. Find the `users` collection
5. Locate the user document you want to make admin (using their uid)
6. Edit the document and change the `role` field from `student` to `admin`
7. Save the changes

### Method 2: Using Flutter App (For Development)

If you want to programmatically set admin roles, you can create a temporary admin setup function:

```dart
// Add this to your AuthService temporarily
Future<void> setUserAsAdmin(String userEmail) async {
  try {
    final querySnapshot = await _firestore
        .collection('users')
        .where('email', isEqualTo: userEmail)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      final userDoc = querySnapshot.docs.first;
      await _firestore.collection('users').doc(userDoc.id).update({
        'role': 'admin',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('User $userEmail is now an admin');
    } else {
      print('User not found');
    }
  } catch (e) {
    print('Error setting admin role: $e');
  }
}
```

### Method 3: Manual Database Setup

You can also directly modify the Firestore document:

1. Document path: `users/{userId}`
2. Update fields:
   - `role`: `"admin"`
   - `updatedAt`: current timestamp

### Admin Capabilities

Once a user is set as admin, they will have access to:

- Admin Panel in the navigation bar
- Create new events
- Edit existing events
- Delete events
- View event statistics
- Manage all events in the system

### Security Notes

- Only set trusted users as admins
- Admin privileges allow full event management
- Consider implementing super-admin roles for user management
- Always backup your database before making role changes

### Default Test Admin

For testing purposes, you can set your own email as admin by:

1. Sign in to the app with your Google account
2. Check the `users` collection in Firestore
3. Update your user document's `role` field to `"admin"`
4. Restart the app to see admin features
