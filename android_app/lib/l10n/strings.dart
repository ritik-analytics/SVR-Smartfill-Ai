class SvrStrings {
  final bool hi;
  const SvrStrings(this.hi);

  String get appName => 'SVR SmartFill AI';
  String get tagline => hi
      ? 'दस्तावेज़ OCR और स्मार्ट फॉर्म ऑटोफिल वर्कस्पेस'
      : 'AI Document OCR & Smart Form Automation';

  // Nav
  String get navOverview => hi ? 'डैशबोर्ड' : 'Overview';
  String get navDocs => hi ? 'दस्तावेज़' : 'Docs';
  String get navForms => hi ? 'फॉर्म' : 'Forms';
  String get navProfiles => hi ? 'प्रोफाइल' : 'Profiles';
  String get navMore => hi ? 'अधिक' : 'More';

  // Sub screens
  String get templates => hi ? 'टेम्पलेट बिल्डर' : 'Template Builder';
  String get voiceAssistant => hi ? 'वॉइस असिस्टेंट' : 'Voice Assistant';
  String get teamRoles => hi ? 'टीम और भूमिकाएँ' : 'Team & Roles';
  String get plansBilling => hi ? 'प्लान और बिलिंग' : 'Plans & Billing';
  String get auditLog => hi ? 'ऑडिट लॉग' : 'Audit Log';
  String get serverSettings => hi ? 'API और सिंक सेटिंग्स' : 'API & Sync Settings';

  // Auth
  String get welcomeTitle => hi ? 'SmartFill AI में स्वागत है' : 'Welcome to SmartFill AI';
  String get welcomeSub => hi
      ? 'सुरक्षित मल्टी-टेनेंट वर्कस्पेस में साइन इन करें या नया बनाएँ।'
      : 'Sign in to your secure workspace or create a new agency account.';
  String get signIn => hi ? 'साइन इन' : 'Sign In';
  String get createWorkspace => hi ? 'वर्कस्पेस बनाएँ' : 'Create Workspace';
  String get tryDemo => hi ? 'इंटरैक्टिव डेमो शुरू करें' : 'Explore Interactive Demo';
  String get demoNote => hi
      ? 'ऑफ़लाइन-फर्स्ट: बिना सर्वर के सभी फ़ीचर तुरंत आज़माएँ'
      : 'Offline-first: test all dynamic features instantly without a server';
  String get fullName => hi ? 'पूरा नाम' : 'Full Name';
  String get email => hi ? 'ईमेल पता' : 'Email Address';
  String get password => hi ? 'पासवर्ड (10+ अक्षर)' : 'Password (min 10 chars)';
  String get organization => hi ? 'संगठन / एजेंसी का नाम' : 'Organization / Agency';
  String get configureApi => hi ? 'API सर्वर URL सेट करें' : 'Configure API Server URL';

  // Overview
  String get workspaceHealth => hi ? 'वर्कस्पेस स्थिति' : 'Workspace Health';
  String get quickActions => hi ? 'त्वरित कार्य' : 'Quick Actions';
  String get recentActivity => hi ? 'हाल की गतिविधि' : 'Recent Activity';
  String get needsReview => hi ? 'समीक्षा बाकी' : 'Needs Review';
  String get verified => hi ? 'सत्यापित' : 'Verified';
  String get profilesLabel => hi ? 'प्रोफाइल' : 'Profiles';
  String get documentsLabel => hi ? 'दस्तावेज़' : 'Documents';
  String get templatesLabel => hi ? 'टेम्पलेट' : 'Templates';
  String get formsLabel => hi ? 'फॉर्म' : 'Forms';
  String get uploadScan => hi ? 'दस्तावेज़ स्कैन / अपलोड' : 'Scan / Upload Doc';
  String get newProfile => hi ? 'नई प्रोफाइल' : 'New Profile';
  String get newForm => hi ? 'नया फॉर्म' : 'New Form';
  String get newTemplate => hi ? 'टेम्पलेट बनाएँ' : 'Build Template';
  String get voiceDictate => hi ? 'आवाज़ से लिखें' : 'Voice Dictate';
  String get completionRate => hi ? 'सत्यापन प्रगति' : 'Review Progress';
  String get safetyDisclaimer => hi
      ? 'AI एक्सट्रैक्शन केवल सुझाव है। आधिकारिक फॉर्म में उपयोग करने से पहले नाम, तिथि, पता और ID ज़रूर जाँचें।'
      : 'AI extraction results are suggestions. Verify names, dates, addresses and ID values before official submission.';
  String get idMaskNotice => hi
      ? 'सुरक्षा नीति: पूर्ण आधार नंबर डिफ़ॉल्ट रूप से सहेजा नहीं जाता; पहचान संख्याएँ मास्क की जाती हैं।'
      : 'Privacy first: full Aadhaar is never stored by default; sensitive IDs stay masked.';

  // Actions
  String get save => hi ? 'सहेजें' : 'Save';
  String get cancel => hi ? 'रद्द करें' : 'Cancel';
  String get search => hi ? 'खोजें...' : 'Search...';
  String get all => hi ? 'सभी' : 'All';
  String get autoFill => hi ? 'प्रोफाइल से ऑटो-फिल' : 'Auto-Fill from Profile';
  String get verifyNow => hi ? 'सत्यापित चिह्नित करें' : 'Mark Verified';
  String get extractToProfile => hi ? 'प्रोफाइल बनाएँ' : 'Create Profile';
  String get signOut => hi ? 'साइन आउट' : 'Sign Out';
  String get demoMode => hi ? 'डेमो मोड' : 'Demo Mode';
  String get liveApi => hi ? 'लाइव API' : 'Live API';
}
