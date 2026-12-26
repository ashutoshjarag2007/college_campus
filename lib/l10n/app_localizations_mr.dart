// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appName => 'कॉलेज कनेक्ट';

  @override
  String get collegeName =>
      'डॉ. डी.वाय. पाटील प्रतिष्ठान अभियांत्रिकी महाविद्यालय\nसालोखे, कोल्हापूर';

  @override
  String get selectRole => 'पुढे जाण्यासाठी आपली भूमिका निवडा';

  @override
  String get admin => 'ॲडमिन';

  @override
  String get teacher => 'शिक्षक';

  @override
  String get student => 'विद्यार्थी';

  @override
  String get adminSubtitle => 'शिक्षक मंजूर करा व अहवाल पहा';

  @override
  String get teacherSubtitle => 'उपस्थिती भरा व विनंत्या व्यवस्थापित करा';

  @override
  String get studentSubtitle => 'नोंदणी करा व उपस्थिती ट्रॅक करा';

  @override
  String get login => 'लॉगिन';

  @override
  String get register => 'नोंदणी';

  @override
  String newUserRegister(String role) {
    return 'नवीन $role? नोंदणी करा';
  }

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get confirmPassword => 'पासवर्डची पुष्टी करा';

  @override
  String get fullName => 'पूर्ण नाव';

  @override
  String get teacherName => 'शिक्षकाचे नाव';

  @override
  String get rollNo => 'कॉलेज रोल क्र.';

  @override
  String get enterEmail => 'ईमेल टाका';

  @override
  String get enterValidEmail => 'वैध ईमेल टाका';

  @override
  String get enterName => 'नाव टाका';

  @override
  String get enterRollNo => 'रोल नंबर टाका';

  @override
  String get enterPassword => 'पासवर्ड टाका';

  @override
  String get minChars => 'किमान 6 अक्षरे';

  @override
  String get passwordsMismatch => 'पासवर्ड जुळत नाहीत';

  @override
  String roleLogin(String role) {
    return '$role लॉगिन';
  }

  @override
  String roleRegistration(String role) {
    return '$role नोंदणी';
  }

  @override
  String notRegisteredAs(String role) {
    return 'हे खाते $role म्हणून नोंदणीकृत नाही.';
  }

  @override
  String get pendingApprovalMsg => 'तुमचे खाते मंजुरीची वाट पाहत आहे.';

  @override
  String get rejectedMsg => 'तुमचे खाते नाकारले गेले आहे. ॲडमिनशी संपर्क साधा.';

  @override
  String get registrationSubmitted =>
      'नोंदणी सबमिट झाली. मंजुरीची वाट पाहत आहे.';

  @override
  String get logout => 'लॉगआउट';

  @override
  String get cancel => 'रद्द करा';

  @override
  String get yesLogout => 'होय, लॉगआउट';

  @override
  String get areYouSureLogout =>
      'तुम्हाला खात्री आहे की तुम्ही लॉगआउट करू इच्छिता?';

  @override
  String get logoutMessage =>
      'College Connect खाते वापरण्यासाठी तुम्हाला पुन्हा साइन इन करावे लागेल.';

  @override
  String get backToLogin => 'लॉगिनवर परत या';

  @override
  String get accountStatus => 'खाते स्थिती';

  @override
  String get awaitingApproval => 'मंजुरीची वाट पाहत आहे';

  @override
  String awaitingApprovalMsg(String role) {
    return 'तुमचे $role खाते मंजुरीची वाट पाहत आहे. ॲडमिन मंजूर करताच हे स्क्रीन आपोआप अपडेट होईल.';
  }

  @override
  String get registrationRejected => 'नोंदणी नाकारली गेली';

  @override
  String rejectedContactAdmin(String role) {
    return 'तुमचे $role खाते नाकारले गेले. तपशीलांसाठी ॲडमिनशी संपर्क साधा.';
  }

  @override
  String get notSignedIn => 'साइन इन केलेले नाही.';

  @override
  String get attendance => 'उपस्थिती';

  @override
  String get myAttendance => 'माझी उपस्थिती';

  @override
  String get reports => 'अहवाल';

  @override
  String get requests => 'विनंत्या';

  @override
  String get profile => 'प्रोफाइल';

  @override
  String get home => 'मुख्यपृष्ठ';

  @override
  String get settings => 'सेटिंग्ज';

  @override
  String get language => 'भाषा';

  @override
  String get theme => 'थीम';

  @override
  String get lightMode => 'लाईट';

  @override
  String get darkMode => 'डार्क';

  @override
  String get systemDefault => 'सिस्टम डीफॉल्ट';

  @override
  String get sessionTimeout => 'सत्र वेळ मर्यादा';

  @override
  String minutes(int count) {
    return '$count मिनिटे';
  }

  @override
  String get security => 'सुरक्षा';

  @override
  String get biometricLock => 'बायोमेट्रिक अ‍ॅप लॉक';

  @override
  String get loginHistory => 'लॉगिन इतिहास';

  @override
  String get logoutAllDevices => 'सर्व डिव्हाइसवरून लॉगआउट';

  @override
  String get present => 'उपस्थित';

  @override
  String get absent => 'अनुपस्थित';

  @override
  String get late => 'उशीराने';

  @override
  String get lectures => 'व्याख्याने';

  @override
  String get overallAttendance => 'एकूण';

  @override
  String get goodAttendance => 'चांगली उपस्थिती';

  @override
  String get lowAttendance => 'कमी उपस्थिती';

  @override
  String get subjectWise => 'विषयानुसार उपस्थिती';

  @override
  String get monthlyReport => 'मासिक अहवाल';

  @override
  String get recentAttendance => 'अलीकडील उपस्थिती';

  @override
  String get noRecords => 'अद्याप उपस्थितीची नोंद नाही.';

  @override
  String get noRequests => 'अद्याप विनंत्या नाहीत.';

  @override
  String get newRequest => 'नवीन विनंती';

  @override
  String get correctionRequest => 'उपस्थिती दुरुस्ती विनंती';

  @override
  String get correctionRequestInfo =>
      'तुमची उपस्थिती चुकीने नोंदवली असल्यास विनंती सबमिट करा. शिक्षक तपासेल — नोंदी थेट बदलता येत नाहीत.';

  @override
  String get requestHistory => 'विनंती इतिहास';

  @override
  String get reason => 'कारण';

  @override
  String get subject => 'विषय';

  @override
  String get lectureNo => 'व्याख्यान क्रमांक (ऐच्छिक)';

  @override
  String get date => 'तारीख';

  @override
  String get submit => 'सबमिट करा';

  @override
  String get teacherRemark => 'शिक्षकांची टिपण्णी';

  @override
  String get pending => 'प्रलंबित';

  @override
  String get approved => 'मंजूर';

  @override
  String get rejected => 'नाकारले';

  @override
  String get status => 'स्थिती';

  @override
  String get department => 'विभाग';

  @override
  String get year => 'वर्ष';

  @override
  String get division => 'तुकडी';

  @override
  String get academicYear => 'शैक्षणिक वर्ष';

  @override
  String get mobile => 'मोबाइल';

  @override
  String get emailLabel => 'ईमेल';

  @override
  String get rollNumber => 'रोल नंबर';

  @override
  String get editProfile => 'नाव / मोबाइल बदला';

  @override
  String get fullNameLabel => 'पूर्ण नाव';

  @override
  String get mobileLabel => 'मोबाइल नंबर';

  @override
  String get save => 'जतन करा';

  @override
  String get notifications => 'सूचना';

  @override
  String get noNotifications => 'सूचना नाहीत.';

  @override
  String get search => 'शोधा';

  @override
  String get loading => 'लोड होत आहे…';

  @override
  String get error => 'त्रुटी';

  @override
  String get failed => 'अयशस्वी';

  @override
  String get success => 'यशस्वी';

  @override
  String get sessionExpiringTitle => 'सत्र लवकरच संपत आहे!';

  @override
  String get sessionExpiringMsg =>
      'निष्क्रियतेमुळे तुमचे सत्र लवकरच संप. सुरू ठेवायचे का?';

  @override
  String get continueSession => 'सत्र सुरू ठेवा';

  @override
  String get logoutNow => 'लॉगआउट';

  @override
  String get chooseLanguage => 'भाषा निवडा';

  @override
  String get logoutAllDevicesTitle => 'सर्व डिव्हाइसवरून लॉगआउट?';

  @override
  String get logoutAllDevicesMsg =>
      'यामुळे इतर सर्व सक्रिय सत्रे बंद होतील. हे डिव्हाइस लॉगिन राहील.';

  @override
  String sessionsTerminated(int count) {
    return '$count सत्रे बंद केली.';
  }

  @override
  String get currentDevice => 'हे डिव्हाइस';

  @override
  String get loginActivity => 'लॉगिन क्रियाकलाप';

  @override
  String get device => 'डिव्हाइस';

  @override
  String get platform => 'प्लॅटफॉर्म';

  @override
  String get loginTime => 'लॉगिन वेळ';

  @override
  String get logoutTime => 'लॉगआउट वेळ';

  @override
  String get sessionDuration => 'कालावधी';

  @override
  String get revoked => 'बंद केले';
}
