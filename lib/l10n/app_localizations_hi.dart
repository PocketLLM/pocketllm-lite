// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'पॉकेट एलएलएम लाइट';

  @override
  String get chatSettings => 'चैट सेटिंग्स';

  @override
  String get enableTools => 'मूल एजेंट उपकरण';

  @override
  String get enableRag => 'ज्ञान का आधार (RAG)';

  @override
  String get temperature => 'तापमान';

  @override
  String get topP => 'टॉप पी';

  @override
  String get systemPrompt => 'सिस्टम प्रॉम्प्ट';

  @override
  String get applyChanges => 'बदलाव लागू करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get deleteMessage => 'संदेश हटाएं';

  @override
  String get clearChat => 'चैट इतिहास मिटाएं';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get benchmarks => 'प्रदर्शन परीक्षण';

  @override
  String get history => 'इतिहास';

  @override
  String get chat => 'चैट';

  @override
  String get language => 'भाषा';

  @override
  String get languageSystemDefault => 'डिवाइस की भाषा';

  @override
  String get languageUnreviewed => 'अनुवाद अभी समीक्षित नहीं है';

  @override
  String get languageCoverageNote =>
      'फ़िलहाल ऐप का केवल कुछ हिस्सा ही अनुवादित है। जिस हिस्से का अनुवाद नहीं है, वह अंग्रेज़ी में दिखता है।';

  @override
  String get modelSetupTitle => 'अपना पहला मॉडल पाएं';

  @override
  String get chatInputAttachImageTitle => 'चित्र संलग्न करें';

  @override
  String get chatInputCamera => 'कैमरा';

  @override
  String get chatInputGallery => 'गैलरी';

  @override
  String get chatInputFileTooLarge => 'फ़ाइल बहुत बड़ी है। 200KB की सीमा है।';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'संदेश बहुत लंबा है। कृपया $maxLength अक्षरों तक सीमित करें।';
  }

  @override
  String get chatInputNoImageCapability =>
      'चुने गए मॉडल में चित्र इनपुट की पुष्टि नहीं हुई है।';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama से कनेक्ट नहीं है';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'कृपया सुनिश्चित करें कि Ollama चल रहा है और कनेक्टेड है। अपनी सेटअप जाँचें और फिर प्रयास करें।';

  @override
  String get chatInputSetupGuide => 'सेटअप गाइड';

  @override
  String get chatInputCannotEnhance =>
      'प्रॉम्प्ट बेहतर नहीं किया जा सकता: Ollama कनेक्ट नहीं है';

  @override
  String get chatInputSelectEnhancer =>
      'पहले सेटिंग्स में प्रॉम्प्ट एन्हांसर मॉडल चुनें।';

  @override
  String get chatInputPromptEnhanced => 'प्रॉम्प्ट बेहतर हो गया!';

  @override
  String get chatInputEnhancementFailed =>
      'सुधार विफल रहा—चुना गया मॉडल और रनटाइम जाँचें।';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API कुंजी आवश्यक है';

  @override
  String get chatInputTavilyKeyBody =>
      'वेब खोज के लिए Tavily API कुंजी आवश्यक है। इसे कॉन्फ़िगर करने के लिए सेटिंग्स पर जाएँ।';

  @override
  String get chatInputWebSearchUnavailableTitle => 'वेब खोज उपलब्ध नहीं है';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'सभी वेब खोज प्रदाता बंद हैं। मुफ़्त प्रदाता चालू करने या कुंजी जोड़ने के लिए सेटिंग्स › वेब खोज खोलें।';

  @override
  String get chatInputAddImage => 'चित्र जोड़ें';

  @override
  String get chatInputChooseImageSource => 'कैमरा या गैलरी से चित्र चुनें';

  @override
  String get chatInputNoVisionSupport =>
      'उपलब्ध नहीं: चुने गए मॉडल में दृष्टि समर्थन की पुष्टि नहीं हुई है';

  @override
  String get chatInputAttachTextFile => 'टेक्स्ट फ़ाइल संलग्न करें';

  @override
  String get chatInputUsePromptTemplate => 'प्रॉम्प्ट टेम्पलेट इस्तेमाल करें';

  @override
  String get chatInputEnhancePrompt => 'प्रॉम्प्ट बेहतर करें';

  @override
  String get chatInputSelectEnhancerHint =>
      'पहले सेटिंग्स में एन्हांसर मॉडल चुनें';

  @override
  String get chatInputEditingMessage => 'संदेश संपादित हो रहा है';

  @override
  String chatInputAttachedFile(String name) {
    return 'संलग्न फ़ाइल $name';
  }

  @override
  String get chatInputHintEnhancing => 'आपका प्रॉम्प्ट बेहतर किया जा रहा है...';

  @override
  String get chatInputHintMessage => 'Pocket LLM को संदेश लिखें...';

  @override
  String get chatInputSelectPersona => 'पर्सोना चुनें';

  @override
  String chatInputActivePersona(String name) {
    return 'सक्रिय पर्सोना: $name';
  }

  @override
  String get chatInputMoreActions => 'अधिक संदेश विकल्प';

  @override
  String get chatInputAddImageTitle => 'चित्र जोड़ें';

  @override
  String get chatInputImageNotVerified =>
      'इस मॉडल के लिए चित्र इनपुट की पुष्टि नहीं हुई है';

  @override
  String get chatInputAttachFile => 'फ़ाइल संलग्न करें';

  @override
  String get chatInputTemplates => 'टेम्पलेट';

  @override
  String get chatInputListening => 'सुन रहा हूँ...';

  @override
  String get chatInputVoiceInput => 'आवाज़ इनपुट';

  @override
  String get chatInputWebSearchEnabled => 'वेब खोज सक्षम है';

  @override
  String get chatInputWebSearchDisabled => 'वेब खोज अक्षम है';

  @override
  String get chatInputStopGenerating => 'जनरेशन रोकें';

  @override
  String get chatInputSendShortcut => 'भेजें (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'AI की सीमाओं के बारे में';

  @override
  String get chatInputAiLimitationsTitle => 'AI की सीमाएँ';

  @override
  String get chatInputAiLimitationsBody =>
      'PocketLLM आपके डिवाइस पर समर्थित मॉडल चला सकता है या आपके द्वारा कॉन्फ़िगर किए गए एंडपॉइंट इस्तेमाल कर सकता है। मॉडल गलती कर सकते हैं या तथ्य गढ़ सकते हैं। महत्वपूर्ण जानकारी की जाँच करें।';

  @override
  String get chatInputGotIt => 'समझ गया';

  @override
  String get chatInputAiDisclaimer =>
      'AI गलती कर सकता है। महत्वपूर्ण जानकारी जाँचें।';

  @override
  String get chatInputSelectAiPersona => 'AI पर्सोना चुनें';

  @override
  String get chatInputManage => 'प्रबंधित करें';

  @override
  String get chatMenuMoreOptions => 'अधिक विकल्प';

  @override
  String get chatMenuVoice => 'आवाज़ बातचीत';

  @override
  String get chatMenuChatSettings => 'चैट सेटिंग्स';

  @override
  String get chatMenuMedia => 'इस चैट के मीडिया';

  @override
  String get chatMenuAppSettings => 'ऐप सेटिंग्स';

  @override
  String get chatMenuUnload => 'मॉडल को मेमोरी से हटाएँ';

  @override
  String get chatBodyScrollToBottom => 'नीचे तक स्क्रॉल करें';

  @override
  String get chatBodyNoModelReady => 'कोई मॉडल तैयार नहीं है';

  @override
  String get chatBodyDisconnectedBody =>
      'डिवाइस पर मॉडल डाउनलोड करें, या Ollama या OpenAI-संगत सर्वर कनेक्ट करें।';

  @override
  String get chatBodyGetModel => 'मॉडल प्राप्त करें';

  @override
  String get chatBodyConnectServer => 'सर्वर कनेक्ट करें';

  @override
  String get chatBodySetupGuide => 'सेटअप गाइड';

  @override
  String get chatBodyRemoteModel => 'रिमोट मॉडल';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'नमस्ते $name, आपके मन में क्या है?';
  }

  @override
  String get chatBodyGreeting => 'नमस्ते, आपके मन में क्या है?';

  @override
  String get chatBodyOnThisPhone => 'इस फ़ोन पर';

  @override
  String get chatBodyYourServer => 'आपका सर्वर';

  @override
  String get chatBodyLoadingModel =>
      '*मॉडल लोड हो रहा है, कृपया प्रतीक्षा करें...*';

  @override
  String get historySearchHint => 'चैट खोजें...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चयनित',
      one: '$count चयनित',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'चैट इतिहास';

  @override
  String get historyCancelSelection => 'चयन रद्द करें';

  @override
  String get historyTagSelected => 'चुनी हुई चैट को टैग करें';

  @override
  String get historyArchiveSelected => 'चुनी हुई चैट आर्काइव करें';

  @override
  String get historyExportSelected => 'चुनी हुई चैट निर्यात करें';

  @override
  String get historyDeleteSelected => 'चुनी हुई चैट हटाएँ';

  @override
  String get historySearchChats => 'चैट खोजें';

  @override
  String get historyFilterChats => 'चैट फ़िल्टर करें';

  @override
  String get historyArchivedChats => 'आर्काइव की गई चैट';

  @override
  String get historyManageChats => 'चैट प्रबंधित करें';

  @override
  String get historyDeselectAll => 'सभी का चयन हटाएँ';

  @override
  String get historySelectAll => 'सभी चुनें';

  @override
  String historyModelFilter(String model) {
    return 'मॉडल: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'टैग: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return 'इसके बाद: $date';
  }

  @override
  String get historyNoResultsTitle => 'कोई परिणाम नहीं मिला';

  @override
  String get historyNoResultsSubtitle => 'खोज या फ़िल्टर बदलकर देखें';

  @override
  String get historyNoChatTitle => 'कोई चैट इतिहास नहीं है';

  @override
  String get historyNoChatSubtitle => 'शुरू करने के लिए नई चैट शुरू करें';

  @override
  String get historyStartNewChat => 'नई चैट शुरू करें';

  @override
  String get historyNoActiveTitle => 'कोई सक्रिय चैट नहीं है';

  @override
  String get historyNoActiveSubtitle => 'आपकी सभी चैट आर्काइव हैं';

  @override
  String get historyViewArchived => 'आर्काइव देखें';

  @override
  String get historyPinned => 'पिन किया हुआ';

  @override
  String get historyRecent => 'हाल की';

  @override
  String get historyNewChat => 'नई चैट';

  @override
  String get historyFilterTitle => 'चैट फ़िल्टर करें';

  @override
  String get historyDateRange => 'तारीख सीमा';

  @override
  String get historyAnytime => 'कभी भी';

  @override
  String get historyLast7Days => 'पिछले 7 दिन';

  @override
  String get historyLast30Days => 'पिछले 30 दिन';

  @override
  String get historyModelLabel => 'मॉडल';

  @override
  String get historyAllModels => 'सभी मॉडल';

  @override
  String get historyTagLabel => 'टैग';

  @override
  String get historyAllTags => 'सभी टैग';

  @override
  String get historyApply => 'लागू करें';

  @override
  String get historyChatOptions => 'चैट विकल्प';

  @override
  String get historyUnpinChat => 'चैट अनपिन करें';

  @override
  String get historyPinChat => 'चैट पिन करें';

  @override
  String get historyChatUnpinned => 'चैट अनपिन हो गई';

  @override
  String get historyChatPinned => 'चैट पिन हो गई';

  @override
  String get historyArchiveChat => 'चैट आर्काइव करें';

  @override
  String get historyChatArchived => 'चैट आर्काइव हो गई';

  @override
  String get historyManageTags => 'टैग प्रबंधित करें';

  @override
  String get historyRenameChat => 'चैट का नाम बदलें';

  @override
  String get historyDeleteChat => 'चैट हटाएँ';

  @override
  String get historyChatTitleLabel => 'चैट शीर्षक';

  @override
  String get historySave => 'सहेजें';

  @override
  String get historyDeleteChatTitle => 'चैट हटाएँ?';

  @override
  String get historyDeleteChatBody => 'यह चैट हमेशा के लिए हटा दी जाएगी।';

  @override
  String get historyDelete => 'हटाएँ';

  @override
  String get historyChatDeleted => 'चैट हटा दी गई!';

  @override
  String get historyDeleteSelectedTitle => 'चुनी हुई चैट हटाएँ?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चैटें हटाएँ? यह वापस नहीं हो सकता।',
      one: '$count चैट हटाएँ? यह वापस नहीं हो सकता।',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'सभी हटाएँ';

  @override
  String get historyChatsDeleted => 'चैटें सफलतापूर्वक हटा दी गईं!';

  @override
  String get historySelectedChatsArchived => 'चुनी हुई चैटें आर्काइव हो गईं';

  @override
  String get historyTagSelectedTitle => 'चुनी हुई चैट को टैग करें';

  @override
  String get historyTagNameLabel => 'टैग का नाम';

  @override
  String get historySuggestions => 'सुझाव';

  @override
  String get historyRemoveTag => 'टैग हटाएँ';

  @override
  String get historyAddTag => 'टैग जोड़ें';

  @override
  String historyTagAdded(String tag) {
    return 'टैग \"$tag\" चैट में जोड़ा गया';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'टैग \"$tag\" चैट से हटाया गया';
  }

  @override
  String get historyOpenChat => 'चैट खोलें';

  @override
  String get onboardingWelcomeTitle => 'PocketLLM में आपका स्वागत है';

  @override
  String get onboardingWelcomeBody =>
      'स्थानीय-प्रथम सहायक, जिसमें नेटवर्क नियंत्रण स्पष्ट है।\n\nइस फ़ोन पर मॉडल चलाएँ, या अपनी पसंद के Ollama या OpenAI-संगत सर्वर से जुड़ें। वैकल्पिक ऑनलाइन सुविधाएँ आपके नियंत्रण में रहती हैं।';

  @override
  String get onboardingSetupTitle => 'सेटअप और चैट';

  @override
  String get onboardingSetupBody =>
      'विश्वसनीय डिवाइस-आधारित मॉडल चुनें, या विश्वसनीय कंप्यूटर पर Ollama सर्वर से जुड़ें। Android/Termux बिल्ड प्रयोगात्मक हैं और Ollama द्वारा आधिकारिक रूप से समर्थित नहीं हैं।\n\nअलग-अलग मॉडल, सिस्टम प्रॉम्प्ट और थीम से अपने अनुभव को निजीकृत करें।';

  @override
  String get onboardingPrivacyTitle => 'गोपनीयता और कनेक्शन नियंत्रण';

  @override
  String get onboardingPrivacyBody =>
      'अपनी गोपनीयता मानकों के अनुसार नेटवर्क अनुमतियाँ कॉन्फ़िगर करें। सभी सेटिंग्स बाद में बदली जा सकती हैं।';

  @override
  String get onboardingAutoUpdateTitle => 'GitHub पर अपडेट स्वतः जाँचें?';

  @override
  String get onboardingAutoUpdateBody =>
      'नए रिलीज़ के लिए api.github.com से जुड़ता है। (डिफ़ॉल्ट: बंद)';

  @override
  String get onboardingOnlineModelsTitle =>
      'वैकल्पिक ऑनलाइन मॉडल ब्राउज़िंग की अनुमति दें?';

  @override
  String get onboardingOnlineModelsBody =>
      'डाउनलोड करने योग्य GGUF मॉडल के लिए Hugging Face पर खोज सक्षम करता है।';

  @override
  String get onboardingStrictOfflineTitle => 'सख़्त ऑफ़लाइन मोड सक्षम करें';

  @override
  String get onboardingStrictOfflineBody =>
      'ऐप स्तर पर सभी गैर-लूपबैक नेटवर्क कॉल ब्लॉक करता है।';

  @override
  String get onboardingGetStarted => 'शुरू करें';

  @override
  String get onboardingNext => 'आगे';

  @override
  String get setupTitle => 'अपना पहला मॉडल प्राप्त करें';

  @override
  String get setupIntro =>
      'मॉडल ही AI है। इस फ़ोन पर एक चलाएँ, या अपने नियंत्रण वाला सर्वर जोड़ें। आप इसे कभी भी बदल सकते हैं।';

  @override
  String get setupNoFitMessage =>
      'इस डिवाइस की मेमोरी और स्टोरेज में कोई कैटलॉग मॉडल फ़िट नहीं होता। आप अपना सर्वर इस्तेमाल कर सकते हैं या GGUF फ़ाइल आयात कर सकते हैं।';

  @override
  String setupCatalogError(String error) {
    return 'मॉडल कैटलॉग लोड नहीं हो सका: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return 'डाउनलोड करें: $name?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '$sizeMb MB Hugging Face से, इसके प्रकाशित आकार और SHA-256 से जाँचकर, फिर इस फ़ोन पर निजी रूप से संग्रहीत किया जाएगा। मीटर वाले कनेक्शन पर Wi-Fi इस्तेमाल करें।\n\nलाइसेंस: $license।';
  }

  @override
  String get setupLicenseNotSupplied => 'कैटलॉग मेटाडेटा में उपलब्ध नहीं';

  @override
  String get setupDiscoveryOffTitle => 'मॉडल खोज बंद है';

  @override
  String get setupDiscoveryOffBody =>
      'सख़्त ऑफ़लाइन मोड या ऑनलाइन मॉडल ब्राउज़िंग चालू है, इसलिए कैटलॉग से संपर्क नहीं होगा। इसे बदलने के लिए एक कदम पीछे जाएँ, या GGUF फ़ाइल आयात करें या नीचे अपना सर्वर इस्तेमाल करें।';

  @override
  String get setupFindTitle => 'इस फ़ोन के लिए मॉडल खोजें';

  @override
  String get setupFindBody =>
      'PocketLLM आपकी खाली मेमोरी और स्टोरेज जाँचता है, फिर फ़िट होने वाले मॉडल दिखाता है। चुनने पर वह Hugging Face से डाउनलोड होता है; कोई व्यक्तिगत डेटा नहीं भेजा जाता।';

  @override
  String get setupFindModels => 'मॉडल खोजें';

  @override
  String get setupCheckingDevice => 'आपका डिवाइस और कैटलॉग जाँचा जा रहा है…';

  @override
  String get setupCouldNotLoad => 'मॉडल लोड नहीं हो सके';

  @override
  String get setupUnknownError => 'अज्ञात त्रुटि।';

  @override
  String get setupTryAgain => 'फिर प्रयास करें';

  @override
  String get setupHeadsUp => 'ध्यान दें';

  @override
  String setupDownloading(String name) {
    return 'डाउनलोड हो रहा है: $name';
  }

  @override
  String get setupModelGeneric => 'मॉडल';

  @override
  String get setupProgressStarting => 'शुरू हो रहा है…';

  @override
  String setupProgress(
      String phase, String percent, String downloaded, String total) {
    return '$phase · $percent% · $downloaded / $total MB';
  }

  @override
  String get setupCancelDownload => 'डाउनलोड रद्द करें';

  @override
  String setupInstalled(String name) {
    return '$name तैयार है';
  }

  @override
  String get setupModelFallbackTitle => 'मॉडल';

  @override
  String get setupInstalledBody =>
      'यह इंस्टॉल है और डिफ़ॉल्ट सेट है। चैट खोलने के लिए शुरू करें दबाएँ। पहला उत्तर मॉडल लोड करता है और कुछ समय ले सकता है।';

  @override
  String get setupUnknown => 'अज्ञात';

  @override
  String setupSizeMb(String sizeMb) {
    return '$sizeMb MB';
  }

  @override
  String setupSizeGb(String sizeGb) {
    return '$sizeGb GB';
  }

  @override
  String setupModelSubtitle(String size, String license, String badge) {
    return '$size · $license · $badge, इस डिवाइस पर अभी लोड-टेस्ट नहीं हुआ';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return 'डाउनलोड करें: $name';
  }

  @override
  String get setupOtherWays => 'शुरू करने के अन्य तरीके';

  @override
  String get setupOwnServerTitle => 'अपना Ollama या संगत सर्वर इस्तेमाल करें';

  @override
  String get setupOwnServerSubtitle => 'गोपनीयता और नेटवर्क में पता सेट करें';

  @override
  String get setupImportGguf => 'पहले से मौजूद GGUF फ़ाइल आयात करें';

  @override
  String get setupDecideLater => 'बाद में तय करें';

  @override
  String get setupDecideLaterSubtitle =>
      'जब मॉडल की ज़रूरत होगी, चैट आपका मार्गदर्शन करेगी';

  @override
  String setupDownloadFailed(String error) {
    return 'डाउनलोड पूरा नहीं हुआ: $error। कुछ भी इंस्टॉल नहीं हुआ; आप फिर प्रयास कर सकते हैं या दूसरा मॉडल चुन सकते हैं।';
  }

  @override
  String get setupDownload => 'डाउनलोड';

  @override
  String setupDeviceSummary(
      String totalRam, String freeRam, String freeStorage) {
    return 'यह डिवाइस: $totalRam RAM ($freeRam खाली), $freeStorage स्टोरेज खाली।';
  }

  @override
  String get setupPhaseDownloading => 'डाउनलोड हो रहा है';

  @override
  String get skillDetailsTitle => 'स्किल विवरण';

  @override
  String get skillNotFound => 'स्किल नहीं मिला';

  @override
  String get skillDescription => 'विवरण';

  @override
  String get skillSource => 'स्रोत';

  @override
  String get skillActive => 'सक्रिय और चल रहा है';

  @override
  String get skillDisabled => 'अक्षम / रुका हुआ';

  @override
  String get skillInstructions => 'स्किल निर्देश';
}
