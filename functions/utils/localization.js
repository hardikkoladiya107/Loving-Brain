/**
 * Localization helpers and EN/HI/ML/TA copy for Cloud Functions emails and
 * server push notifications.
 */

const SUPPORTED_LOCALES = ["en", "hi", "ml", "ta"];

/**
 * Normalizes any app language name or BCP-47 tag into `en | hi | ml | ta`.
 * @param {string} raw
 * @return {"en"|"hi"|"ml"|"ta"}
 */
function normalizeLanguageCode(raw) {
  const clean = String(raw || "").trim().toLowerCase();
  if (!clean) return "en";
  if (
    clean === "hi" ||
    clean.startsWith("hi-") ||
    clean.startsWith("hi_") ||
    clean.includes("hindi") ||
    clean.includes("हिन्दी") ||
    clean.includes("हिंदी")
  ) {
    return "hi";
  }
  if (
    clean === "ml" ||
    clean.startsWith("ml-") ||
    clean.startsWith("ml_") ||
    clean.includes("malayalam") ||
    clean.includes("മലയാളം")
  ) {
    return "ml";
  }
  if (
    clean === "ta" ||
    clean.startsWith("ta-") ||
    clean.startsWith("ta_") ||
    clean.includes("tamil") ||
    clean.includes("தமிழ்")
  ) {
    return "ta";
  }
  return "en";
}

/**
 * Resolves the target locale from a Firestore user document and optional fallback.
 * @param {object} userData
 * @param {string} [fallbackLocale]
 * @return {"en"|"hi"|"ml"|"ta"}
 */
function resolveUserLocale(userData, fallbackLocale = "en") {
  const user = userData && typeof userData === "object" ? userData : {};
  const candidates = [
    user.preferred_language,
    user.language,
    user.locale,
    fallbackLocale,
  ];
  for (const candidate of candidates) {
    if (candidate != null && String(candidate).trim()) {
      const code = normalizeLanguageCode(String(candidate));
      if (code !== "en" || String(candidate).trim().toLowerCase().startsWith("en")) {
        return code;
      }
    }
  }
  return normalizeLanguageCode(fallbackLocale);
}

/**
 * Replaces `{key}` tokens inside template strings.
 * @param {string} template
 * @param {object} [params]
 * @return {string}
 */
function interpolate(template, params = {}) {
  let out = String(template || "");
  for (const [key, value] of Object.entries(params)) {
    out = out.split(`{${key}}`).join(String(value ?? ""));
  }
  return out;
}

const EMAIL_COPY = {
  otp: {
    en: {
      subject: "Your Loving Brain Verification Code",
      htmlTitle: "Loving Brain Verification Code",
      tagline: "Understand patterns. Know what to try next.",
      heading: "Your Verification Code",
      intro:
        "Welcome to Loving Brain! Use the verification code below to confirm your email and access your account.",
      expiresHtml:
        "⏱️ This code will expire in <span style=\"color: #F06D4D;\">10 minutes</span>.",
      expiresText: "This code expires in 10 minutes.",
      securityNote:
        "If you didn't request this verification code, you can safely ignore this email. Never share this code with anyone.",
      footerTagline: "Nurturing calm, connected families.",
      footerAutomated:
        "This is an automated security email. Please do not reply directly.",
      textBody: "Your Loving Brain verification code is {otpCode}. It expires in 10 minutes.",
    },
    hi: {
      subject: "आपका Loving Brain सत्यापन कोड",
      htmlTitle: "Loving Brain सत्यापन कोड",
      tagline: "पैटर्न समझें। जानें कि आगे क्या आज़माना है।",
      heading: "आपका सत्यापन कोड",
      intro:
        "Loving Brain में आपका स्वागत है! अपना ईमेल सत्यापित करने और अपने खाते में प्रवेश करने के लिए नीचे दिया गया कोड दर्ज करें।",
      expiresHtml:
        "⏱️ यह कोड <span style=\"color: #F06D4D;\">10 मिनट</span> में समाप्त हो जाएगा।",
      expiresText: "यह कोड 10 मिनट में समाप्त हो जाएगा।",
      securityNote:
        "यदि आपने यह सत्यापन कोड नहीं माँगा है, तो आप इस ईमेल को अनदेखा कर सकते हैं। यह कोड किसी के साथ साझा न करें।",
      footerTagline: "शांत और जुड़े हुए परिवारों का पोषण।",
      footerAutomated:
        "यह एक स्वचालित सुरक्षा ईमेल है। कृपया इसका सीधा उत्तर न दें।",
      textBody: "आपका Loving Brain सत्यापन कोड {otpCode} है। यह 10 मिनट में समाप्त हो जाएगा।",
    },
    ml: {
      subject: "നിങ്ങളുടെ Loving Brain സ്ഥിരീകരണ കോഡ്",
      htmlTitle: "Loving Brain സ്ഥിരീകരണ കോഡ്",
      tagline: "രീതികൾ മനസ്സിലാക്കൂ. അടുത്തതായി എന്തുചെയ്യണമെന്ന് അറിയൂ.",
      heading: "നിങ്ങളുടെ സ്ഥിരീകരണ കോഡ്",
      intro:
        "Loving Brain-ലേക്ക് സ്വാഗതം! നിങ്ങളുടെ ഇമെയിൽ സ്ഥിരീകരിച്ച് അക്കൗണ്ടിൽ പ്രവേശിക്കാൻ താഴെയുള്ള കോഡ് ഉപയോഗിക്കുക.",
      expiresHtml:
        "⏱️ ഈ കോഡ് <span style=\"color: #F06D4D;\">10 മിനിറ്റിനുള്ളിൽ</span> കാലഹരണപ്പെടും.",
      expiresText: "ഈ കോഡ് 10 മിനിറ്റിനുള്ളിൽ കാലഹരണപ്പെടും.",
      securityNote:
        "നിങ്ങൾ ഈ സ്ഥിരീകരണ കോഡ് ആവശ്യപ്പെട്ടിട്ടില്ലെങ്കിൽ ഈ ഇമെയിൽ അവഗണിക്കാം. ഈ കോഡ് ആരുമായും പങ്കിടരുത്.",
      footerTagline: "ശാന്തവും പരസ്പര ബന്ധമുള്ളതുമായ കുടുംബങ്ങളെ വളർത്തുന്നു.",
      footerAutomated:
        "ഇതൊരു സ്വയംപ്രവർത്തിത സുരക്ഷാ ഇമെയിലാണ്. ദയവായി നേരിട്ട് മറുപടി നൽകരുത്.",
      textBody: "നിങ്ങളുടെ Loving Brain സ്ഥിരീകരണ കോഡ് {otpCode} ആണ്. ഇത് 10 മിനിറ്റിനുള്ളിൽ കാലഹരണപ്പെടും.",
    },
    ta: {
      subject: "உங்கள் Loving Brain சரிபார்ப்புக் குறியீடு",
      htmlTitle: "Loving Brain சரிபார்ப்புக் குறியீடு",
      tagline: "முறைமைகளைப் புரிந்துகொள்ளுங்கள். அடுத்து என்ன முயற்சிப்பது என அறிந்திடுங்கள்.",
      heading: "உங்கள் சரிபார்ப்புக் குறியீடு",
      intro:
        "Loving Brain-க்கு நல்வரவு! உங்கள் மின்னஞ்சலை உறுதிப்படுத்தி கணக்கிற்குள் செல்ல கீழே உள்ள குறியீட்டைப் பயன்படுத்தவும்.",
      expiresHtml:
        "⏱️ இந்தக் குறியீடு <span style=\"color: #F06D4D;\">10 நிமிடங்களில்</span> காலாவதியாகும்.",
      expiresText: "இந்தக் குறியீடு 10 நிமிடங்களில் காலாவதியாகும்.",
      securityNote:
        "நீங்கள் இந்தச் சரிபார்ப்புக் குறியீட்டைக் கோரவில்லையென்றால், இந்த மின்னஞ்சலைப் புறக்கணிக்கலாம். இக்குறியீட்டை யாருடனும் பகிர வேண்டாம்.",
      footerTagline: "அமைதியான, இணைந்த குடும்பங்களை வளர்ப்பது.",
      footerAutomated:
        "இது ஒரு தானியங்கி பாதுகாப்பு மின்னஞ்சல். தயவுசெய்து நேரடியாகப் பதிலளிக்க வேண்டாம்.",
      textBody: "உங்கள் Loving Brain சரிபார்ப்புக் குறியீடு {otpCode}. இது 10 நிமிடங்களில் காலாவதியாகும்.",
    },
  },
  invitation: {
    en: {
      fallbackParent: "A parent",
      fallbackChild: "your child",
      subject: "{fromParentName} invited you to Loving Brain",
      title: "You're invited",
      htmlIntro:
        "<strong>{fromParentName}</strong> invited you to care for <strong>{childrenNames}</strong>.",
      preheader: "{fromParentName} invited you to care for {childrenNames}.",
      openButton: "Open invitation",
      expiresShort: "Expires in 14 days",
      expiresSentence: "This invitation expires in 14 days.",
      appStore: "App Store",
      playStore: "Google Play",
      ignoreNotice: "If you did not expect this, you can ignore this email.",
      textIntro:
        "{fromParentName} invited you to care for {childrenNames} on Loving Brain.",
      textOpen: "Open the invitation: {invitationLink}",
    },
    hi: {
      fallbackParent: "एक अभिभावक",
      fallbackChild: "आपके बच्चे",
      subject: "{fromParentName} ने आपको Loving Brain पर आमंत्रित किया है",
      title: "आपको आमंत्रित किया गया है",
      htmlIntro:
        "<strong>{fromParentName}</strong> ने आपको <strong>{childrenNames}</strong> की देखभाल के लिए आमंत्रित किया है।",
      preheader: "{fromParentName} ने आपको {childrenNames} की देखभाल के लिए आमंत्रित किया है।",
      openButton: "आमंत्रण खोलें",
      expiresShort: "14 दिनों में समाप्त होगा",
      expiresSentence: "यह आमंत्रण 14 दिनों में समाप्त हो जाएगा।",
      appStore: "App Store",
      playStore: "Google Play",
      ignoreNotice: "यदि आप इसकी उम्मीद नहीं कर रहे थे, तो आप इस ईमेल को अनदेखा कर सकते हैं।",
      textIntro:
        "{fromParentName} ने आपको Loving Brain पर {childrenNames} की देखभाल के लिए आमंत्रित किया है।",
      textOpen: "आमंत्रण खोलें: {invitationLink}",
    },
    ml: {
      fallbackParent: "ഒരു രക്ഷിതാവ്",
      fallbackChild: "നിങ്ങളുടെ കുട്ടി",
      subject: "{fromParentName} നിങ്ങളെ Loving Brain-ലേക്ക് ക്ഷണിച്ചു",
      title: "നിങ്ങൾക്ക് ക്ഷണമുണ്ട്",
      htmlIntro:
        "<strong>{fromParentName}</strong> നിങ്ങളെ <strong>{childrenNames}</strong>-നെ പരിചരിക്കാൻ ക്ഷണിച്ചു.",
      preheader: "{fromParentName} നിങ്ങളെ {childrenNames}-നെ പരിചരിക്കാൻ ക്ഷണിച്ചു.",
      openButton: "ക്ഷണം തുറക്കുക",
      expiresShort: "14 ദിവസത്തിനുള്ളിൽ കാലഹരണപ്പെടും",
      expiresSentence: "ഈ ക്ഷണം 14 ദിവസത്തിനുള്ളിൽ കാലഹരണപ്പെടും.",
      appStore: "App Store",
      playStore: "Google Play",
      ignoreNotice: "നിങ്ങൾ ഇത് പ്രതീക്ഷിച്ചിരുന്നില്ലെങ്കിൽ ഈ ഇമെയിൽ അവഗണിക്കാം.",
      textIntro:
        "{fromParentName} നിങ്ങളെ Loving Brain-ൽ {childrenNames}-നെ പരിചരിക്കാൻ ക്ഷണിച്ചു.",
      textOpen: "ക്ഷണം തുറക്കുക: {invitationLink}",
    },
    ta: {
      fallbackParent: "ஒரு பெற்றோர்",
      fallbackChild: "உங்கள் குழந்தை",
      subject: "{fromParentName} உங்களை Loving Brain-க்கு அழைத்துள்ளார்",
      title: "நீங்கள் அழைக்கப்பட்டுள்ளீர்கள்",
      htmlIntro:
        "<strong>{fromParentName}</strong> உங்களை <strong>{childrenNames}</strong>-ஐப் பராமரிக்க அழைத்துள்ளார்.",
      preheader: "{fromParentName} உங்களை {childrenNames}-ஐப் பராமரிக்க அழைத்துள்ளார்.",
      openButton: "அழைப்பைத் திறக்கவும்",
      expiresShort: "14 நாட்களில் காலாவதியாகும்",
      expiresSentence: "இந்த அழைப்பு 14 நாட்களில் காலாவதியாகும்.",
      appStore: "App Store",
      playStore: "Google Play",
      ignoreNotice: "நீங்கள் இதை எதிர்பார்க்கவில்லை என்றால், இந்த மின்னஞ்சலைப் புறக்கணிக்கலாம்.",
      textIntro:
        "{fromParentName} உங்களை Loving Brain-இல் {childrenNames}-ஐப் பராமரிக்க அழைத்துள்ளார்.",
      textOpen: "அழைப்பைத் திறக்கவும்: {invitationLink}",
    },
  },
};

const PUSH_COPY = {
  routine: {
    en: {
      title: "Daily routine",
      body: "Time for your routine!",
      bodyWithDesc: "Reminder: {description}",
    },
    hi: {
      title: "दैनिक दिनचर्या",
      body: "आपकी दिनचर्या का समय हो गया है!",
      bodyWithDesc: "रिमाइंडर: {description}",
    },
    ml: {
      title: "ദൈനംദിന ദിനചര്യ",
      body: "നിങ്ങളുടെ ദിനചര്യയ്ക്കുള്ള സമയമായി!",
      bodyWithDesc: "ഓർമ്മപ്പെടുത്തൽ: {description}",
    },
    ta: {
      title: "தினசரி வழக்கம்",
      body: "உங்கள் தினசரி வழக்கத்திற்கான நேரம்!",
      bodyWithDesc: "நினைவூட்டல்: {description}",
    },
  },
  shared_event: {
    en: {
      title: "Schedule reminder",
      body: "You have an event coming up.",
      bodyWithTitle: "Coming up: {title}",
    },
    hi: {
      title: "शेड्यूल रिमाइंडर",
      body: "आपका एक आगामी कार्यक्रम है।",
      bodyWithTitle: "आगामी: {title}",
    },
    ml: {
      title: "ഷെഡ്യൂൾ ഓർമ്മപ്പെടുത്തൽ",
      body: "നിങ്ങൾക്ക് ഉടൻ ഒരു പരിപാടിയുണ്ട്.",
      bodyWithTitle: "വരാനിരിക്കുന്നത്: {title}",
    },
    ta: {
      title: "அட்டவணை நினைவூட்டல்",
      body: "உங்களுக்கு வரவிருக்கும் நிகழ்வு ஒன்று உள்ளது.",
      bodyWithTitle: "வரவிருப்பது: {title}",
    },
  },
  announcement: {
    en: {
      title: "LovingBrain Update",
      body: "New guidance is available in your family plan.",
    },
    hi: {
      title: "LovingBrain अपडेट",
      body: "आपके पारिवारिक प्लान में नया मार्गदर्शन उपलब्ध है।",
    },
    ml: {
      title: "LovingBrain അപ്‌ഡേറ്റ്",
      body: "നിങ്ങളുടെ കുടുംബ പ്ലാനിൽ പുതിയ മാർഗ്ഗനിർദ്ദേശം ലഭ്യമാണ്.",
    },
    ta: {
      title: "LovingBrain புதுப்பிப்பு",
      body: "உங்கள் குடும்பத் திட்டத்தில் புதிய வழிகாட்டல் உள்ளது.",
    },
  },
  energy_bridge: {
    en: {
      title: "LovingBrain ⚡",
      fallbackChild: "Your child",
      body: "Time to slow things down - {childName} has been in high energy for {minutes} minutes",
    },
    hi: {
      title: "LovingBrain ⚡",
      fallbackChild: "आपका बच्चा",
      body: "अब धीमा होने का समय है — {childName} पिछले {minutes} मिनट से उच्च ऊर्जा में है।",
    },
    ml: {
      title: "LovingBrain ⚡",
      fallbackChild: "നിങ്ങളുടെ കുട്ടി",
      body: "ഇനി വേഗത കുറയ്ക്കാം — {childName} കഴിഞ്ഞ {minutes} മിനിറ്റായി ഉയർന്ന ഊർജ്ജത്തിലാണ്.",
    },
    ta: {
      title: "LovingBrain ⚡",
      fallbackChild: "உங்கள் குழந்தை",
      body: "வேகத்தைக் குறைக்கும் நேரம் — {childName} கடந்த {minutes} நிமிடங்களாக அதிக சுறுசுறுப்பில் உள்ளார்.",
    },
  },
  co_parent_invitation: {
    en: {
      title: "Co-parent invitation",
      body: "{fromName} invited you to care for {childrenNames}",
    },
    hi: {
      title: "सह-अभिभावक आमंत्रण",
      body: "{fromName} ने आपको {childrenNames} की देखभाल के लिए आमंत्रित किया है",
    },
    ml: {
      title: "സഹ-രക്ഷാകർതൃ ക്ഷണം",
      body: "{fromName} നിങ്ങളെ {childrenNames}-നെ പരിചരിക്കാൻ ക്ഷണിച്ചു",
    },
    ta: {
      title: "இணைப் பெற்றோர் அழைப்பு",
      body: "{fromName} உங்களை {childrenNames}-ஐப் பராமரிக்க அழைத்துள்ளார்",
    },
  },
  pass_expiring: {
    en: {
      title: "Your Care Pass is expiring soon",
      bodyFinal:
        "Your sponsored Care Pass ends in a few days. Review renewal or continue with a Personal Care Pass.",
      bodyEarly:
        "15 days left on your Care Pass. Renew through your clinic or switch to a Personal Care Pass anytime.",
    },
    hi: {
      title: "आपका Care Pass जल्द समाप्त हो रहा है",
      bodyFinal:
        "आपका प्रायोजित Care Pass कुछ ही दिनों में समाप्त होगा। नवीनीकरण देखें या Personal Care Pass से जारी रखें।",
      bodyEarly:
        "आपके Care Pass में 15 दिन शेष हैं। अपने क्लिनिक से नवीनीकरण करें या कभी भी Personal Care Pass पर स्विच करें।",
    },
    ml: {
      title: "നിങ്ങളുടെ Care Pass ഉടൻ കാലഹരണപ്പെടും",
      bodyFinal:
        "നിങ്ങളുടെ സ്പോൺസർ ചെയ്ത Care Pass ഏതാനും ദിവസങ്ങൾക്കുള്ളിൽ അവസാനിക്കും. പുതുക്കുകയോ Personal Care Pass ഉപയോഗിക്കുകയോ ചെയ്യുക.",
      bodyEarly:
        "നിങ്ങളുടെ Care Pass-ൽ 15 ദിവസം ബാക്കിയുണ്ട്. ക്ലിനിക് വഴി പുതുക്കുകയോ Personal Care Pass-ലേക്ക് മാറുകയോ ചെയ്യുക.",
    },
    ta: {
      title: "உங்கள் Care Pass விரைவில் காலாவதியாகிறது",
      bodyFinal:
        "உங்கள் Care Pass சில நாட்களில் முடிவடைகிறது. புதுப்பிப்பைப் பார்க்கவும் அல்லது Personal Care Pass உடன் தொடரவும்.",
      bodyEarly:
        "உங்கள் Care Pass-க்கு 15 நாட்கள் உள்ளன. உங்கள் கிளினிக் மூலம் புதுப்பிக்கவும் அல்லது Personal Care Pass-க்கு மாறவும்.",
    },
  },
  post_visit_booked: {
    en: {
      title: "Clinic visit check-in",
      body: "Did {childName} attend the {stageLabel} visit? Update the visit and doses received.",
    },
    hi: {
      title: "क्लिनिक विज़िट चेक-इन",
      body: "क्या {childName} ने {stageLabel} विज़िट पूरी की? विज़िट और दिए गए टीकों का विवरण अपडेट करें।",
    },
    ml: {
      title: "ക്ലിനിക് സന്ദർശന ചെക്ക്-ഇൻ",
      body: "{childName} {stageLabel} സന്ദർശനത്തിൽ പങ്കെടുത്തോ? സന്ദർശനവും ലഭിച്ച ഡോസുകളും അപ്‌ഡേറ്റ് ചെയ്യുക.",
    },
    ta: {
      title: "கிளினிக் வருகைப் பதிவு",
      body: "{childName} {stageLabel} வருகையில் கலந்துகொண்டாரா? வருகையையும் பெற்ற அளவுகளையும் புதுப்பிக்கவும்.",
    },
  },
  upcoming_clinic_visit: {
    en: {
      title: "Upcoming clinic visit",
      bodyWithClinic: "Reminder: {childName}'s visit at {clinicName} is scheduled for {date}.",
      bodyPlain: "Reminder: {childName}'s care visit is scheduled for {date}.",
    },
    hi: {
      title: "आगामी क्लिनिक विज़िट",
      bodyWithClinic: "रिमाइंडर: {clinicName} में {childName} की विज़िट {date} के लिए निर्धारित है।",
      bodyPlain: "रिमाइंडर: {childName} की देखभाल विज़िट {date} के लिए निर्धारित है।",
    },
    ml: {
      title: "വരാനിരിക്കുന്ന ക്ലിനിക് സന്ദർശനം",
      bodyWithClinic: "ഓർമ്മപ്പെടുത്തൽ: {clinicName}-ൽ {childName}-ന്റെ സന്ദർശനം {date}-ന് നിശ്ചയിച്ചിട്ടുണ്ട്.",
      bodyPlain: "ഓർമ്മപ്പെടുത്തൽ: {childName}-ന്റെ പരിചരണ സന്ദർശനം {date}-ന് നിശ്ചയിച്ചിട്ടുണ്ട്.",
    },
    ta: {
      title: "வரவிருக்கும் கிளினிக் வருகை",
      bodyWithClinic: "நினைவூட்டல்: {clinicName}-இல் {childName}-இன் வருகை {date} அன்று திட்டமிடப்பட்டுள்ளது.",
      bodyPlain: "நினைவூட்டல்: {childName}-இன் பராமரிப்பு வருகை {date} அன்று திட்டமிடப்பட்டுள்ளது.",
    },
  },
  prepare_for_visit: {
    en: {
      title: "Prepare Pre-OPD Summary",
      body: "Jot down 3 quick notes for {childName} in under a minute before you go.",
    },
    hi: {
      title: "Pre-OPD सारांश तैयार करें",
      body: "जाने से पहले एक मिनट से कम समय में {childName} के लिए 3 त्वरित नोट्स लिख लें।",
    },
    ml: {
      title: "Pre-OPD സംഗ്രഹം തയ്യാറാക്കുക",
      body: "പോകുന്നതിന് മുമ്പ് ഒരു മിനിറ്റിൽ താഴെ സമയത്തിനുള്ളിൽ {childName}-നായി 3 ചെറിയ കുറിപ്പുകൾ തയ്യാറാക്കുക.",
    },
    ta: {
      title: "Pre-OPD சுருக்கத்தைத் தயார் செய்யுங்கள்",
      body: "செல்வதற்கு முன் ஒரு நிமிடத்திற்குள் {childName}-க்காக 3 விரைவுக் குறிப்புகளை எழுதி வையுங்கள்.",
    },
  },
  followup_care: {
    en: {
      title: "Follow-up care reminder",
      bodyWithClinic:
        "{childName}'s follow-up visit at {clinicName} for open doses ({stageLabel}) is scheduled around today.",
      bodyPlain:
        "{childName}'s clinic-confirmed follow-up for {stageLabel} is scheduled around today.",
    },
    hi: {
      title: "फ़ॉलो-अप देखभाल रिमाइंडर",
      bodyWithClinic:
        "शेष टीकों ({stageLabel}) के लिए {clinicName} में {childName} की फ़ॉलो-अप विज़िट आज के आसपास निर्धारित है।",
      bodyPlain:
        "{stageLabel} के लिए {childName} का क्लिनिक द्वारा पुष्ट फ़ॉलो-अप आज के आसपास निर्धारित है।",
    },
    ml: {
      title: "തുടർ പരിചരണ ഓർമ്മപ്പെടുത്തൽ",
      bodyWithClinic:
        "ബാക്കിയുള്ള ഡോസുകൾക്കായി ({stageLabel}) {clinicName}-ൽ {childName}-ന്റെ തുടർ സന്ദർശനം ഇന്നോടടുത്ത് നിശ്ചയിച്ചിട്ടുണ്ട്.",
      bodyPlain:
        "{stageLabel}-നായി ക്ലിനിക് സ്ഥിരീകരിച്ച {childName}-ന്റെ തുടർ സന്ദർശനം ഇന്നോടടുത്ത് നിശ്ചയിച്ചിട്ടുണ്ട്.",
    },
    ta: {
      title: "தொடர் பராமரிப்பு நினைவூட்டல்",
      bodyWithClinic:
        "மீதமுள்ள அளவுகளுக்காக ({stageLabel}) {clinicName}-இல் {childName}-இன் தொடர் வருகை இன்றைய ஒட்டி திட்டமிடப்பட்டுள்ளது.",
      bodyPlain:
        "{stageLabel}-க்கான {childName}-இன் கிளினிக் உறுதிப்படுத்திய தொடர் வருகை இன்றைய ஒட்டி உள்ளது.",
    },
  },
  post_visit_window: {
    en: {
      title: "Update your care visit",
      body: "Did {childName} attend the {stageLabel} visit? Update the visit and doses received.",
    },
    hi: {
      title: "अपनी देखभाल विज़िट अपडेट करें",
      body: "क्या {childName} ने {stageLabel} विज़िट पूरी की? विज़िट और दिए गए टीकों को अपडेट करें।",
    },
    ml: {
      title: "പരിചരണ സന്ദർശനം അപ്‌ഡേറ്റ് ചെയ്യുക",
      body: "{childName} {stageLabel} സന്ദർശനത്തിൽ പങ്കെടുത്തോ? സന്ദർശനവും ലഭിച്ച ഡോസുകളും അപ്‌ഡേറ്റ് ചെയ്യുക.",
    },
    ta: {
      title: "உங்கள் பராமரிப்பு வருகையைப் புதுப்பிக்கவும்",
      body: "{childName} {stageLabel} வருகையில் கலந்துகொண்டாரா? வருகையையும் பெற்ற அளவுகளையும் புதுப்பிக்கவும்.",
    },
  },
  due_soon_stage: {
    en: {
      title: "{stageLabel} care window",
      bodyWithClinic: "{childName}'s {stageLabel} visit is coming up. Book with {clinicName}.",
      bodyPlain: "{childName}'s {stageLabel} care window is coming up. View what may be due next.",
    },
    hi: {
      title: "{stageLabel} देखभाल समय",
      bodyWithClinic: "{childName} की {stageLabel} विज़िट नजदीक है। {clinicName} पर बुक करें।",
      bodyPlain: "{childName} का {stageLabel} देखभाल समय नजदीक है। देखें आगे क्या आवश्यक है।",
    },
    ml: {
      title: "{stageLabel} പരിചരണ ഘട്ടം",
      bodyWithClinic: "{childName}-ന്റെ {stageLabel} സന്ദർശനം അടുത്തിരിക്കുന്നു. {clinicName}-ൽ ബുക്ക് ചെയ്യുക.",
      bodyPlain: "{childName}-ന്റെ {stageLabel} പരിചരണ ഘട്ടം അടുത്തിരിക്കുന്നു. അടുത്തതായി എന്താണെന്ന് കാണുക.",
    },
    ta: {
      title: "{stageLabel} பராமரிப்புக் காலம்",
      bodyWithClinic: "{childName}-இன் {stageLabel} வருகை நெருங்குகிறது. {clinicName}-இல் முன்பதிவு செய்யுங்கள்.",
      bodyPlain: "{childName}-இன் {stageLabel} பராமரிப்புக் காலம் நெருங்குகிறது. அடுத்து என்ன என்பதைப் பாருங்கள்.",
    },
  },
  optional_vaccine: {
    en: {
      title: "Optional vaccine reminder: {vaccineTitle}",
      bodyWithChild: "You set a reminder to ask your pediatrician about {vaccineTitle} for {childName}.",
      bodyPlain: "You set a reminder to ask your pediatrician about {vaccineTitle}.",
    },
    hi: {
      title: "वैकल्पिक टीका रिमाइंडर: {vaccineTitle}",
      bodyWithChild: "आपने {childName} के लिए {vaccineTitle} के बारे में अपने बाल रोग विशेषज्ञ से पूछने का रिमाइंडर सेट किया है।",
      bodyPlain: "आपने {vaccineTitle} के बारे में अपने बाल रोग विशेषज्ञ से पूछने का रिमाइंडर सेट किया है।",
    },
    ml: {
      title: "ഐച്ഛിക വാക്സിൻ ഓർമ്മപ്പെടുത്തൽ: {vaccineTitle}",
      bodyWithChild: "{childName}-നായി {vaccineTitle}-നെക്കുറിച്ച് നിങ്ങളുടെ പീഡിയാട്രീഷ്യനോട് ചോദിക്കാൻ നിങ്ങൾ ഒരു ഓർമ്മപ്പെടുത്തൽ സജ്ജമാക്കി.",
      bodyPlain: "{vaccineTitle}-നെക്കുറിച്ച് നിങ്ങളുടെ പീഡിയാട്രീഷ്യനോട് ചോദിക്കാൻ നിങ്ങൾ ഒരു ഓർമ്മപ്പെടുത്തൽ സജ്ജമാക്കി.",
    },
    ta: {
      title: "விருப்பத் தடுப்பூசி நினைவூட்டல்: {vaccineTitle}",
      bodyWithChild: "{childName}-க்காக {vaccineTitle} குறித்து உங்கள் குழந்தை மருத்துவரிடம் கேட்க நினைவூட்டல் அமைத்துள்ளீர்கள்.",
      bodyPlain: "{vaccineTitle} குறித்து உங்கள் குழந்தை மருத்துவரிடம் கேட்க நினைவூட்டல் அமைத்துள்ளீர்கள்.",
    },
  },
};

/**
 * Returns localized OTP email subject/body templates for the requested language.
 * @param {string} language
 * @return {object}
 */
function getOtpEmailCopy(language) {
  const code = normalizeLanguageCode(language);
  return {code, ...EMAIL_COPY.otp[code]};
}

/**
 * Returns localized co-parent invitation email templates for the requested language.
 * @param {string} language
 * @return {object}
 */
function getInvitationEmailCopy(language) {
  const code = normalizeLanguageCode(language);
  return {code, ...EMAIL_COPY.invitation[code]};
}

/**
 * Returns localized push notification copy with interpolated parameters.
 * @param {string} key
 * @param {string} language
 * @param {object} params
 * @return {object}
 */
function getPushCopy(key, language, params = {}) {
  const code = normalizeLanguageCode(language);
  const table = PUSH_COPY[key] || {};
  const entry = table[code] || table.en || {};
  const out = {};
  for (const [k, v] of Object.entries(entry)) {
    out[k] = typeof v === "string" ? interpolate(v, params) : v;
  }
  out.code = code;
  return out;
}

module.exports = {
  SUPPORTED_LOCALES,
  normalizeLanguageCode,
  resolveUserLocale,
  interpolate,
  getOtpEmailCopy,
  getInvitationEmailCopy,
  getPushCopy,
};
