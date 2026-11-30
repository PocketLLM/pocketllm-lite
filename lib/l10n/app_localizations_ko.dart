// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'PocketLLM 라이트';

  @override
  String get chatSettings => '대화 설정';

  @override
  String get enableTools => '네이티브 에이전트 도구';

  @override
  String get enableRag => '지식 베이스 (RAG)';

  @override
  String get temperature => '온도';

  @override
  String get topP => '탑P';

  @override
  String get systemPrompt => '시스템 프롬프트';

  @override
  String get applyChanges => '변경 적용';

  @override
  String get cancel => '취소';

  @override
  String get deleteMessage => '메시지 삭제';

  @override
  String get clearChat => '대화 비우기';

  @override
  String get settings => '설정';

  @override
  String get benchmarks => '벤치마크';

  @override
  String get history => '기록';

  @override
  String get chat => '채팅';

  @override
  String get language => '언어';

  @override
  String get languageSystemDefault => '기기 언어';

  @override
  String get languageUnreviewed => '아직 검토되지 않은 번역';

  @override
  String get languageCoverageNote =>
      '현재 앱의 일부만 번역되어 있습니다. 번역이 없는 부분은 영어로 표시됩니다.';

  @override
  String get modelSetupTitle => '첫 모델 받기';

  @override
  String get chatInputAttachImageTitle => '이미지 첨부';

  @override
  String get chatInputCamera => '카메라';

  @override
  String get chatInputGallery => '갤러리';

  @override
  String get chatInputFileTooLarge => '파일이 너무 큽니다. 200KB 이하로 첨부해 주세요.';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return '메시지가 너무 깁니다. $maxLength자 이하로 입력해 주세요.';
  }

  @override
  String get chatInputNoImageCapability => '선택한 모델은 이미지 입력 기능이 확인되지 않았습니다.';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama 연결 안 됨';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Ollama가 실행 중이고 연결되어 있는지 확인하세요. 설정을 확인한 후 다시 시도해 주세요.';

  @override
  String get chatInputSetupGuide => '설정 가이드';

  @override
  String get chatInputCannotEnhance => '프롬프트를 개선할 수 없습니다: Ollama 연결 안 됨';

  @override
  String get chatInputSelectEnhancer => '먼저 설정에서 프롬프트 개선 모델을 선택하세요.';

  @override
  String get chatInputPromptEnhanced => '프롬프트가 개선되었습니다!';

  @override
  String get chatInputEnhancementFailed => '개선에 실패했습니다. 선택한 모델과 실행 환경을 확인하세요.';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API 키가 필요합니다';

  @override
  String get chatInputTavilyKeyBody =>
      '웹 검색에는 Tavily API 키가 필요합니다. 설정에서 키를 등록해 주세요.';

  @override
  String get chatInputWebSearchUnavailableTitle => '웹 검색을 사용할 수 없음';

  @override
  String get chatInputWebSearchUnavailableBody =>
      '모든 웹 검색 제공자가 꺼져 있습니다. 설정 › 웹 검색에서 무료 제공자를 켜거나 키를 추가하세요.';

  @override
  String get chatInputAddImage => '이미지 추가';

  @override
  String get chatInputChooseImageSource => '카메라 또는 갤러리에서 이미지를 선택하세요';

  @override
  String get chatInputNoVisionSupport => '사용 불가: 선택한 모델은 시각 기능이 확인되지 않았습니다';

  @override
  String get chatInputAttachTextFile => '텍스트 파일 첨부';

  @override
  String get chatInputUsePromptTemplate => '프롬프트 템플릿 사용';

  @override
  String get chatInputEnhancePrompt => '프롬프트 개선';

  @override
  String get chatInputSelectEnhancerHint => '먼저 설정에서 개선 모델을 선택하세요';

  @override
  String get chatInputEditingMessage => '메시지 편집 중';

  @override
  String chatInputAttachedFile(String name) {
    return '첨부된 파일: $name';
  }

  @override
  String get chatInputHintEnhancing => '프롬프트를 개선하는 중...';

  @override
  String get chatInputHintMessage => 'Pocket LLM에 메시지 보내기...';

  @override
  String get chatInputSelectPersona => '페르소나 선택';

  @override
  String chatInputActivePersona(String name) {
    return '활성 페르소나: $name';
  }

  @override
  String get chatInputMoreActions => '추가 메시지 작업';

  @override
  String get chatInputAddImageTitle => '이미지 추가';

  @override
  String get chatInputImageNotVerified => '이 모델은 이미지 입력이 확인되지 않았습니다';

  @override
  String get chatInputAttachFile => '파일 첨부';

  @override
  String get chatInputTemplates => '템플릿';

  @override
  String get chatInputListening => '듣는 중...';

  @override
  String get chatInputVoiceInput => '음성 입력';

  @override
  String get chatInputWebSearchEnabled => '웹 검색 켜짐';

  @override
  String get chatInputWebSearchDisabled => '웹 검색 꺼짐';

  @override
  String get chatInputStopGenerating => '생성 중지';

  @override
  String get chatInputSendShortcut => '전송 (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'AI의 한계에 대해';

  @override
  String get chatInputAiLimitationsTitle => 'AI의 한계';

  @override
  String get chatInputAiLimitationsBody =>
      'PocketLLM은 호환 모델을 기기에서 실행하거나 설정한 엔드포인트를 사용할 수 있습니다. 모델은 실수를 하거나 사실을 지어낼 수 있으니 중요한 내용은 확인하세요.';

  @override
  String get chatInputGotIt => '알겠습니다';

  @override
  String get chatInputAiDisclaimer => 'AI는 실수를 할 수 있습니다. 중요한 정보는 확인하세요.';

  @override
  String get chatInputSelectAiPersona => 'AI 페르소나 선택';

  @override
  String get chatInputManage => '관리';

  @override
  String get chatMenuMoreOptions => '추가 옵션';

  @override
  String get chatMenuVoice => '음성 대화';

  @override
  String get chatMenuChatSettings => '대화 설정';

  @override
  String get chatMenuMedia => '이 대화의 미디어';

  @override
  String get chatMenuAppSettings => '앱 설정';

  @override
  String get chatMenuUnload => '메모리에서 모델 언로드';

  @override
  String get chatBodyScrollToBottom => '맨 아래로 스크롤';

  @override
  String get chatBodyNoModelReady => '사용 가능한 모델 없음';

  @override
  String get chatBodyDisconnectedBody =>
      '기기용 모델을 다운로드하거나 Ollama 또는 OpenAI 호환 서버에 연결하세요.';

  @override
  String get chatBodyGetModel => '모델 가져오기';

  @override
  String get chatBodyConnectServer => '서버 연결';

  @override
  String get chatBodySetupGuide => '설정 가이드';

  @override
  String get chatBodyRemoteModel => '원격 모델';

  @override
  String chatBodyGreetingNamed(String name) {
    return '$name님, 안녕하세요! 어떤 이야기를 나눠볼까요?';
  }

  @override
  String get chatBodyGreeting => '안녕하세요! 어떤 이야기를 나눠볼까요?';

  @override
  String get chatBodyOnThisPhone => '이 기기에서';

  @override
  String get chatBodyYourServer => '내 서버';

  @override
  String get chatBodyLoadingModel => '*모델을 불러오는 중입니다. 잠시만 기다려 주세요...*';

  @override
  String get historySearchHint => '대화 검색...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 선택됨',
      one: '$count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => '대화 기록';

  @override
  String get historyCancelSelection => '선택 취소';

  @override
  String get historyTagSelected => '선택한 대화에 태그 지정';

  @override
  String get historyArchiveSelected => '선택한 대화 보관';

  @override
  String get historyExportSelected => '선택한 대화 내보내기';

  @override
  String get historyDeleteSelected => '선택한 대화 삭제';

  @override
  String get historySearchChats => '대화 검색';

  @override
  String get historyFilterChats => '대화 필터';

  @override
  String get historyArchivedChats => '보관된 대화';

  @override
  String get historyManageChats => '대화 관리';

  @override
  String get historyDeselectAll => '전체 선택 해제';

  @override
  String get historySelectAll => '전체 선택';

  @override
  String historyModelFilter(String model) {
    return '모델: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return '태그: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return '이후: $date';
  }

  @override
  String get historyNoResultsTitle => '검색 결과가 없습니다';

  @override
  String get historyNoResultsSubtitle => '검색어나 필터를 조정해 보세요';

  @override
  String get historyNoChatTitle => '대화 기록이 없습니다';

  @override
  String get historyNoChatSubtitle => '새 대화를 시작해 보세요';

  @override
  String get historyStartNewChat => '새 대화 시작';

  @override
  String get historyNoActiveTitle => '진행 중인 대화가 없습니다';

  @override
  String get historyNoActiveSubtitle => '모든 대화가 보관되었습니다';

  @override
  String get historyViewArchived => '보관된 대화 보기';

  @override
  String get historyPinned => '고정됨';

  @override
  String get historyRecent => '최근';

  @override
  String get historyNewChat => '새 대화';

  @override
  String get historyFilterTitle => '대화 필터링';

  @override
  String get historyDateRange => '기간';

  @override
  String get historyAnytime => '전체 기간';

  @override
  String get historyLast7Days => '최근 7일';

  @override
  String get historyLast30Days => '최근 30일';

  @override
  String get historyModelLabel => '모델';

  @override
  String get historyAllModels => '모든 모델';

  @override
  String get historyTagLabel => '태그';

  @override
  String get historyAllTags => '모든 태그';

  @override
  String get historyApply => '적용';

  @override
  String get historyChatOptions => '대화 옵션';

  @override
  String get historyUnpinChat => '대화 고정 해제';

  @override
  String get historyPinChat => '대화 고정';

  @override
  String get historyChatUnpinned => '대화 고정이 해제되었습니다';

  @override
  String get historyChatPinned => '대화가 고정되었습니다';

  @override
  String get historyArchiveChat => '대화 보관';

  @override
  String get historyChatArchived => '대화가 보관되었습니다';

  @override
  String get historyManageTags => '태그 관리';

  @override
  String get historyRenameChat => '대화 이름 변경';

  @override
  String get historyDeleteChat => '대화 삭제';

  @override
  String get historyChatTitleLabel => '대화 제목';

  @override
  String get historySave => '저장';

  @override
  String get historyDeleteChatTitle => '대화를 삭제할까요?';

  @override
  String get historyDeleteChatBody => '이 대화는 영구적으로 삭제됩니다.';

  @override
  String get historyDelete => '삭제';

  @override
  String get historyChatDeleted => '대화가 삭제되었습니다!';

  @override
  String get historyDeleteSelectedTitle => '선택한 대화를 삭제할까요?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개의 대화를 삭제할까요? 되돌릴 수 없습니다.',
      one: '$count개의 대화를 삭제할까요? 되돌릴 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => '전체 삭제';

  @override
  String get historyChatsDeleted => '대화가 삭제되었습니다!';

  @override
  String get historySelectedChatsArchived => '선택한 대화를 보관했습니다';

  @override
  String get historyTagSelectedTitle => '선택한 대화에 태그 지정';

  @override
  String get historyTagNameLabel => '태그 이름';

  @override
  String get historySuggestions => '추천 태그';

  @override
  String get historyRemoveTag => '태그 제거';

  @override
  String get historyAddTag => '태그 추가';

  @override
  String historyTagAdded(String tag) {
    return '대화에 $tag 태그를 추가했습니다';
  }

  @override
  String historyTagRemoved(String tag) {
    return '대화에서 $tag 태그를 제거했습니다';
  }

  @override
  String get historyOpenChat => '대화 열기';

  @override
  String get onboardingWelcomeTitle => 'PocketLLM에 오신 것을 환영합니다';

  @override
  String get onboardingWelcomeBody =>
      '네트워크 제어가 명확한 로컬 우선 어시스턴트입니다.\n\n이 기기에서 모델을 실행하거나 원하는 Ollama 또는 OpenAI 호환 서버에 연결하세요. 선택적 온라인 기능은 항상 사용자가 제어합니다.';

  @override
  String get onboardingSetupTitle => '설정 및 대화';

  @override
  String get onboardingSetupBody =>
      '확인된 기기용 모델을 선택하거나 신뢰하는 컴퓨터의 Ollama 서버에 연결하세요. Android/Termux 빌드는 실험적이며 Ollama에서 공식 지원하지 않습니다.\n\n다양한 모델, 시스템 프롬프트, 테마로 사용 환경을 꾸밀 수 있습니다.';

  @override
  String get onboardingPrivacyTitle => '개인정보 및 연결 제어';

  @override
  String get onboardingPrivacyBody =>
      '원하는 개인정보 보호 수준에 맞게 네트워크 권한을 설정하세요. 모든 설정은 나중에 변경할 수 있습니다.';

  @override
  String get onboardingAutoUpdateTitle => 'GitHub에서 자동으로 업데이트를 확인할까요?';

  @override
  String get onboardingAutoUpdateBody =>
      '새 릴리스를 확인하기 위해 api.github.com에 연결합니다. (기본값: 꺼짐)';

  @override
  String get onboardingOnlineModelsTitle => '온라인 모델 탐색을 허용할까요?';

  @override
  String get onboardingOnlineModelsBody =>
      '다운로드 가능한 GGUF 모델을 Hugging Face에서 검색할 수 있습니다.';

  @override
  String get onboardingStrictOfflineTitle => '엄격한 오프라인 모드 사용';

  @override
  String get onboardingStrictOfflineBody => '루프백 외의 모든 네트워크 호출을 앱 수준에서 차단합니다.';

  @override
  String get onboardingGetStarted => '시작하기';

  @override
  String get onboardingNext => '다음';

  @override
  String get setupTitle => '첫 모델 준비하기';

  @override
  String get setupIntro =>
      '모델이 바로 AI입니다. 이 기기에서 실행하거나 직접 관리하는 서버에 연결하세요. 언제든지 변경할 수 있습니다.';

  @override
  String get setupNoFitMessage =>
      '이 기기의 메모리와 저장 공간에 맞는 카탈로그 모델이 없습니다. 직접 만든 서버를 사용하거나 GGUF 파일을 가져올 수 있습니다.';

  @override
  String setupCatalogError(String error) {
    return '모델 카탈로그를 불러올 수 없습니다: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '$name 다운로드할까요?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return 'Hugging Face에서 $sizeMb MB를 다운로드하여 공개된 크기와 SHA-256으로 검증한 뒤 이 기기에 안전하게 저장합니다. 데이터 요금제를 사용 중이라면 Wi-Fi를 이용하세요.\n\n라이선스: $license.';
  }

  @override
  String get setupLicenseNotSupplied => '카탈로그 정보에 없음';

  @override
  String get setupDiscoveryOffTitle => '모델 검색이 꺼져 있습니다';

  @override
  String get setupDiscoveryOffBody =>
      '엄격한 오프라인 모드 또는 온라인 모델 탐색 스위치가 켜져 있어 카탈로그에 연결하지 않습니다. 이전 단계로 돌아가 설정을 변경하거나, GGUF 파일을 가져오거나 아래에서 직접 서버를 사용하세요.';

  @override
  String get setupFindTitle => '이 기기에 맞는 모델 찾기';

  @override
  String get setupFindBody =>
      'PocketLLM이 사용 가능한 메모리와 저장 공간을 확인한 뒤 설치 가능한 모델을 표시합니다. 모델을 선택하면 Hugging Face에서 다운로드하며 개인 정보는 전송되지 않습니다.';

  @override
  String get setupFindModels => '모델 찾기';

  @override
  String get setupCheckingDevice => '기기와 카탈로그를 확인하는 중…';

  @override
  String get setupCouldNotLoad => '모델을 불러오지 못했습니다';

  @override
  String get setupUnknownError => '알 수 없는 오류입니다.';

  @override
  String get setupTryAgain => '다시 시도';

  @override
  String get setupHeadsUp => '참고';

  @override
  String setupDownloading(String name) {
    return '$name 다운로드 중';
  }

  @override
  String get setupModelGeneric => '모델';

  @override
  String get setupProgressStarting => '시작하는 중…';

  @override
  String setupProgress(
      String phase, String percent, String downloaded, String total) {
    return '$phase · $percent% · $downloaded/$total MB';
  }

  @override
  String get setupCancelDownload => '다운로드 취소';

  @override
  String setupInstalled(String name) {
    return '$name 사용 준비가 완료되었습니다';
  }

  @override
  String get setupModelFallbackTitle => '모델';

  @override
  String get setupInstalledBody =>
      '설치되어 기본 모델로 설정되었습니다. 시작하기를 누르면 채팅이 열립니다. 첫 응답은 모델을 불러오느라 시간이 걸릴 수 있습니다.';

  @override
  String get setupUnknown => '알 수 없음';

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
    return '$size · $license · $badge · 이 기기에서 로드 테스트되지 않음';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return '$name 다운로드';
  }

  @override
  String get setupOtherWays => '다른 시작 방법';

  @override
  String get setupOwnServerTitle => '내 Ollama 또는 호환 서버 사용';

  @override
  String get setupOwnServerSubtitle => '개인정보 및 네트워크에서 주소를 설정하세요';

  @override
  String get setupImportGguf => '기존 GGUF 파일 가져오기';

  @override
  String get setupDecideLater => '나중에 결정';

  @override
  String get setupDecideLaterSubtitle => '모델이 필요할 때 채팅에서 안내합니다';

  @override
  String setupDownloadFailed(String error) {
    return '다운로드가 완료되지 않았습니다: $error. 설치된 항목이 없습니다. 다시 시도하거나 다른 모델을 선택하세요.';
  }

  @override
  String get setupDownload => '다운로드';

  @override
  String setupDeviceSummary(
      String totalRam, String freeRam, String freeStorage) {
    return '이 기기: RAM $totalRam(여유 $freeRam), 저장 공간 $freeStorage 여유.';
  }

  @override
  String get setupPhaseDownloading => '다운로드 중';

  @override
  String get skillDetailsTitle => '스킬 세부정보';

  @override
  String get skillNotFound => '스킬을 찾을 수 없음';

  @override
  String get skillDescription => '설명';

  @override
  String get skillSource => '소스';

  @override
  String get skillActive => '활성 및 실행 중';

  @override
  String get skillDisabled => '비활성화 / 일시 중지';

  @override
  String get skillInstructions => '스킬 지침';
}
