// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'कॉलेज कनेक्ट';

  @override
  String get collegeName =>
      'डॉ. डी.वाई. पाटिल संस्थान अभियांत्रिकी महाविद्यालय\nसालोखे, कोल्हापुर';

  @override
  String get selectRole => 'जारी रखने के लिए अपनी भूमिका चुनें';

  @override
  String get admin => 'एडमिन';

  @override
  String get teacher => 'शिक्षक';

  @override
  String get student => 'छात्र';

  @override
  String get adminSubtitle => 'शिक्षकों को स्वीकृत करें और रिपोर्ट देखें';

  @override
  String get teacherSubtitle => 'उपस्थिति भरें और अनुरोध प्रबंधित करें';

  @override
  String get studentSubtitle => 'रजिस्टर करें और अपनी उपस्थिति ट्रैक करें';

  @override
  String get login => 'लॉगिन';

  @override
  String get register => 'रजिस्टर';

  @override
  String newUserRegister(String role) {
    return 'नए $role? रजिस्टर करें';
  }

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get confirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get fullName => 'पूरा नाम';

  @override
  String get teacherName => 'शिक्षक का नाम';

  @override
  String get rollNo => 'कॉलेज रोल नं.';

  @override
  String get enterEmail => 'ईमेल दर्ज करें';

  @override
  String get enterValidEmail => 'मान्य ईमेल दर्ज करें';

  @override
  String get enterName => 'नाम दर्ज करें';

  @override
  String get enterRollNo => 'रोल नंबर दर्ज करें';

  @override
  String get enterPassword => 'पासवर्ड दर्ज करें';

  @override
  String get minChars => 'न्यूनतम 6 अक्षर';

  @override
  String get passwordsMismatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String roleLogin(String role) {
    return '$role लॉगिन';
  }

  @override
  String roleRegistration(String role) {
    return '$role पंजीकरण';
  }

  @override
  String notRegisteredAs(String role) {
    return 'यह खाता $role के रूप में पंजीकृत नहीं है।';
  }

  @override
  String get pendingApprovalMsg => 'आपका खाता स्वीकृति की प्रतीक्षा में है।';

  @override
  String get rejectedMsg =>
      'आपका खाता अस्वीकृत कर दिया गया है। एडमिन से संपर्क करें।';

  @override
  String get registrationSubmitted =>
      'पंजीकरण सबमिट हो गया। स्वीकृति की प्रतीक्षा है।';

  @override
  String get logout => 'लॉगआउट';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get yesLogout => 'हां, लॉगआउट';

  @override
  String get areYouSureLogout => 'क्या आप वाकई लॉगआउट करना चाहते हैं?';

  @override
  String get logoutMessage =>
      'College Connect खाते का उपयोग करने के लिए आपको फिर से साइन इन करना होगा।';

  @override
  String get backToLogin => 'लॉगिन पर वापस जाएं';

  @override
  String get accountStatus => 'खाता स्थिति';

  @override
  String get awaitingApproval => 'स्वीकृति की प्रतीक्षा';

  @override
  String awaitingApprovalMsg(String role) {
    return 'आपका $role खाता स्वीकृति की प्रतीक्षा में है। एडमिन स्वीकृत करते ही यह स्क्रीन स्वतः अपडेट हो जाएगी।';
  }

  @override
  String get registrationRejected => 'पंजीकरण अस्वीकृत';

  @override
  String rejectedContactAdmin(String role) {
    return 'आपका $role खाता अस्वीकृत कर दिया गया। विवरण के लिए एडमिन से संपर्क करें।';
  }

  @override
  String get notSignedIn => 'साइन इन नहीं किया गया।';

  @override
  String get attendance => 'उपस्थिति';

  @override
  String get myAttendance => 'मेरी उपस्थिति';

  @override
  String get reports => 'रिपोर्ट';

  @override
  String get requests => 'अनुरोध';

  @override
  String get profile => 'प्रोफ़ाइल';

  @override
  String get home => 'होम';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get language => 'भाषा';

  @override
  String get theme => 'थीम';

  @override
  String get lightMode => 'लाइट';

  @override
  String get darkMode => 'डार्क';

  @override
  String get systemDefault => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get sessionTimeout => 'सत्र समय सीमा';

  @override
  String minutes(int count) {
    return '$count मिनट';
  }

  @override
  String get security => 'सुरक्षा';

  @override
  String get biometricLock => 'बायोमेट्रिक ऐप लॉक';

  @override
  String get loginHistory => 'लॉगिन इतिहास';

  @override
  String get logoutAllDevices => 'सभी डिवाइस से लॉगआउट';

  @override
  String get present => 'उपस्थित';

  @override
  String get absent => 'अनुपस्थित';

  @override
  String get late => 'विलंबित';

  @override
  String get lectures => 'व्याख्यान';

  @override
  String get overallAttendance => 'कुल';

  @override
  String get goodAttendance => 'अच्छी उपस्थिति';

  @override
  String get lowAttendance => 'कम उपस्थिति';

  @override
  String get subjectWise => 'विषयवार उपस्थिति';

  @override
  String get monthlyReport => 'मासिक रिपोर्ट';

  @override
  String get recentAttendance => 'हाल की उपस्थिति';

  @override
  String get noRecords => 'अभी कोई उपस्थिति रिकॉर्ड नहीं।';

  @override
  String get noRequests => 'अभी कोई अनुरोध नहीं।';

  @override
  String get newRequest => 'नया अनुरोध';

  @override
  String get correctionRequest => 'उपस्थिति सुधार अनुरोध';

  @override
  String get correctionRequestInfo =>
      'यदि आपकी उपस्थिति गलत दर्ज हुई है, तो अनुरोध सबमिट करें। शिक्षक समीक्षा करेंगे — रिकॉर्ड सीधे संपादित नहीं किए जा सकते।';

  @override
  String get requestHistory => 'अनुरोध इतिहास';

  @override
  String get reason => 'कारण';

  @override
  String get subject => 'विषय';

  @override
  String get lectureNo => 'व्याख्यान संख्या (वैकल्पिक)';

  @override
  String get date => 'तारीख';

  @override
  String get submit => 'सबमिट करें';

  @override
  String get teacherRemark => 'शिक्षक टिप्पणी';

  @override
  String get pending => 'लंबित';

  @override
  String get approved => 'स्वीकृत';

  @override
  String get rejected => 'अस्वीकृत';

  @override
  String get status => 'स्थिति';

  @override
  String get department => 'विभाग';

  @override
  String get year => 'वर्ष';

  @override
  String get division => 'डिवीज़न';

  @override
  String get academicYear => 'शैक्षणिक वर्ष';

  @override
  String get mobile => 'मोबाइल';

  @override
  String get emailLabel => 'ईमेल';

  @override
  String get rollNumber => 'रोल नंबर';

  @override
  String get editProfile => 'नाम / मोबाइल संपादित करें';

  @override
  String get fullNameLabel => 'पूरा नाम';

  @override
  String get mobileLabel => 'मोबाइल नंबर';

  @override
  String get save => 'सहेजें';

  @override
  String get notifications => 'सूचनाएं';

  @override
  String get noNotifications => 'कोई सूचना नहीं।';

  @override
  String get search => 'खोजें';

  @override
  String get loading => 'लोड हो रहा है…';

  @override
  String get error => 'त्रुटि';

  @override
  String get failed => 'विफल';

  @override
  String get success => 'सफल';

  @override
  String get sessionExpiringTitle => 'सत्र जल्द समाप्त हो रहा है!';

  @override
  String get sessionExpiringMsg =>
      'निष्क्रियता के कारण आपका सत्र जल्द समाप्त होने वाला है। क्या आप जारी रखना चाहते हैं?';

  @override
  String get continueSession => 'सत्र जारी रखें';

  @override
  String get logoutNow => 'लॉगआउट';

  @override
  String get chooseLanguage => 'भाषा चुनें';

  @override
  String get logoutAllDevicesTitle => 'सभी डिवाइस से लॉगआउट?';

  @override
  String get logoutAllDevicesMsg =>
      'इससे अन्य सभी सक्रिय सत्र बंद हो जाएंगे। यह डिवाइस लॉगिन रहेगा।';

  @override
  String sessionsTerminated(int count) {
    return '$count सत्र समाप्त किए गए।';
  }

  @override
  String get currentDevice => 'यह डिवाइस';

  @override
  String get loginActivity => 'लॉगिन गतिविधि';

  @override
  String get device => 'डिवाइस';

  @override
  String get platform => 'प्लेटफ़ॉर्म';

  @override
  String get loginTime => 'लॉगिन समय';

  @override
  String get logoutTime => 'लॉगआउट समय';

  @override
  String get sessionDuration => 'अवधि';

  @override
  String get revoked => 'समाप्त';
}
