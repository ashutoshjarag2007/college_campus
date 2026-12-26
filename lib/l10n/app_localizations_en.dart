// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'College Connect';

  @override
  String get collegeName =>
      'Dr. D.Y. Patil Pratishthan\'s College of Engineering\nSalokhenagar, Kolhapur';

  @override
  String get selectRole => 'Select your role to continue';

  @override
  String get admin => 'Admin';

  @override
  String get teacher => 'Teacher';

  @override
  String get student => 'Student';

  @override
  String get adminSubtitle => 'Approve teachers & view reports';

  @override
  String get teacherSubtitle => 'Mark attendance & manage requests';

  @override
  String get studentSubtitle => 'Register & track your attendance';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String newUserRegister(String role) {
    return 'New $role? Register';
  }

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get fullName => 'Full Name';

  @override
  String get teacherName => 'Teacher Name';

  @override
  String get rollNo => 'College Roll No';

  @override
  String get enterEmail => 'Enter email';

  @override
  String get enterValidEmail => 'Enter valid email';

  @override
  String get enterName => 'Enter name';

  @override
  String get enterRollNo => 'Enter roll number';

  @override
  String get enterPassword => 'Enter password';

  @override
  String get minChars => 'Min 6 characters';

  @override
  String get passwordsMismatch => 'Passwords do not match';

  @override
  String roleLogin(String role) {
    return '$role Login';
  }

  @override
  String roleRegistration(String role) {
    return '$role Registration';
  }

  @override
  String notRegisteredAs(String role) {
    return 'This account is not registered as $role.';
  }

  @override
  String get pendingApprovalMsg => 'Your account is pending approval.';

  @override
  String get rejectedMsg => 'Your account has been rejected. Contact admin.';

  @override
  String get registrationSubmitted =>
      'Registration submitted. Awaiting approval.';

  @override
  String get logout => 'Logout';

  @override
  String get cancel => 'Cancel';

  @override
  String get yesLogout => 'Yes, Logout';

  @override
  String get areYouSureLogout => 'Are you sure you want to logout?';

  @override
  String get logoutMessage =>
      'You will need to sign in again to access your College Connect account.';

  @override
  String get backToLogin => 'Back to Login';

  @override
  String get accountStatus => 'Account Status';

  @override
  String get awaitingApproval => 'Awaiting Approval';

  @override
  String awaitingApprovalMsg(String role) {
    return 'Your $role account is pending approval. This screen updates automatically once an admin approves you.';
  }

  @override
  String get registrationRejected => 'Registration Rejected';

  @override
  String rejectedContactAdmin(String role) {
    return 'Your $role account was rejected. Contact the admin for details.';
  }

  @override
  String get notSignedIn => 'Not signed in.';

  @override
  String get attendance => 'Attendance';

  @override
  String get myAttendance => 'My Attendance';

  @override
  String get reports => 'Reports';

  @override
  String get requests => 'Requests';

  @override
  String get profile => 'Profile';

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get lightMode => 'Light';

  @override
  String get darkMode => 'Dark';

  @override
  String get systemDefault => 'System Default';

  @override
  String get sessionTimeout => 'Session Timeout';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get security => 'Security';

  @override
  String get biometricLock => 'Biometric App Lock';

  @override
  String get loginHistory => 'Login History';

  @override
  String get logoutAllDevices => 'Logout All Devices';

  @override
  String get present => 'Present';

  @override
  String get absent => 'Absent';

  @override
  String get late => 'Late';

  @override
  String get lectures => 'Lectures';

  @override
  String get overallAttendance => 'Overall';

  @override
  String get goodAttendance => 'Good Attendance';

  @override
  String get lowAttendance => 'Low Attendance';

  @override
  String get subjectWise => 'Subject-wise Attendance';

  @override
  String get monthlyReport => 'Monthly Report';

  @override
  String get recentAttendance => 'Recent Attendance';

  @override
  String get noRecords => 'No attendance records yet.';

  @override
  String get noRequests => 'No requests submitted yet.';

  @override
  String get newRequest => 'New Request';

  @override
  String get correctionRequest => 'Correction Request';

  @override
  String get correctionRequestInfo =>
      'If your attendance was marked incorrectly, submit a request. A teacher will review it — records cannot be edited directly.';

  @override
  String get requestHistory => 'Request History';

  @override
  String get reason => 'Reason';

  @override
  String get subject => 'Subject';

  @override
  String get lectureNo => 'Lecture number (optional)';

  @override
  String get date => 'Date';

  @override
  String get submit => 'Submit';

  @override
  String get teacherRemark => 'Teacher remark';

  @override
  String get pending => 'Pending';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get status => 'Status';

  @override
  String get department => 'Department';

  @override
  String get year => 'Year';

  @override
  String get division => 'Division';

  @override
  String get academicYear => 'Academic Year';

  @override
  String get mobile => 'Mobile';

  @override
  String get emailLabel => 'Email';

  @override
  String get rollNumber => 'Roll Number';

  @override
  String get editProfile => 'Edit Name / Mobile';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get mobileLabel => 'Mobile Number';

  @override
  String get save => 'Save';

  @override
  String get notifications => 'Notifications';

  @override
  String get noNotifications => 'No notifications.';

  @override
  String get search => 'Search';

  @override
  String get loading => 'Loading…';

  @override
  String get error => 'Error';

  @override
  String get failed => 'Failed';

  @override
  String get success => 'Success';

  @override
  String get sessionExpiringTitle => 'Session Expiring Soon!';

  @override
  String get sessionExpiringMsg =>
      'Your session is about to expire due to inactivity. Would you like to continue?';

  @override
  String get continueSession => 'Continue Session';

  @override
  String get logoutNow => 'Logout';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get logoutAllDevicesTitle => 'Logout All Devices?';

  @override
  String get logoutAllDevicesMsg =>
      'This will sign out all other active sessions. This device will stay logged in.';

  @override
  String sessionsTerminated(int count) {
    return '$count session(s) terminated.';
  }

  @override
  String get currentDevice => 'This device';

  @override
  String get loginActivity => 'Login Activity';

  @override
  String get device => 'Device';

  @override
  String get platform => 'Platform';

  @override
  String get loginTime => 'Login Time';

  @override
  String get logoutTime => 'Logout Time';

  @override
  String get sessionDuration => 'Duration';

  @override
  String get revoked => 'Terminated';
}
