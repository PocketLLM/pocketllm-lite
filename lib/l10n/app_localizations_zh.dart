// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'PocketLLM 精简版';

  @override
  String get chatSettings => '对话设置';

  @override
  String get enableTools => '原生智能代理工具';

  @override
  String get enableRag => '离线知识库 (RAG)';

  @override
  String get temperature => '温度';

  @override
  String get topP => '核采样 (Top P)';

  @override
  String get systemPrompt => '系统提示词';

  @override
  String get applyChanges => '保存并应用';

  @override
  String get cancel => '取消';

  @override
  String get deleteMessage => '删除消息';

  @override
  String get clearChat => '清空对话记录';

  @override
  String get settings => '设置';

  @override
  String get benchmarks => '性能测试';

  @override
  String get history => '历史记录';

  @override
  String get chat => '对话';

  @override
  String get language => '语言';

  @override
  String get languageSystemDefault => '设备语言';

  @override
  String get languageUnreviewed => '翻译尚未审核';

  @override
  String get languageCoverageNote => '目前只有部分界面已完成翻译，未翻译的内容会以英文显示。';

  @override
  String get modelSetupTitle => '获取你的第一个模型';

  @override
  String get chatInputAttachImageTitle => '附加图片';

  @override
  String get chatInputCamera => '相机';

  @override
  String get chatInputGallery => '相册';

  @override
  String get chatInputFileTooLarge => '文件过大，请限制在 200KB 以内。';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return '消息过长，请限制在 $maxLength 个字符以内。';
  }

  @override
  String get chatInputNoImageCapability => '所选模型没有已验证的图片输入能力。';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama 未连接';

  @override
  String get chatInputOllamaNotConnectedBody => '请确保 Ollama 正在运行并已连接。检查设置后重试。';

  @override
  String get chatInputSetupGuide => '设置指南';

  @override
  String get chatInputCannotEnhance => '无法优化提示词：Ollama 未连接';

  @override
  String get chatInputSelectEnhancer => '请先在设置中选择提示词优化模型。';

  @override
  String get chatInputPromptEnhanced => '提示词已优化！';

  @override
  String get chatInputEnhancementFailed => '优化失败，请检查所选模型和运行环境。';

  @override
  String get chatInputTavilyKeyTitle => '需要 Tavily API 密钥';

  @override
  String get chatInputTavilyKeyBody => '网页搜索需要 Tavily API 密钥，请前往设置进行配置。';

  @override
  String get chatInputWebSearchUnavailableTitle => '网页搜索不可用';

  @override
  String get chatInputWebSearchUnavailableBody =>
      '所有网页搜索服务都已关闭。请前往 设置 › 网页搜索 开启免费服务或添加密钥。';

  @override
  String get chatInputAddImage => '添加图片';

  @override
  String get chatInputChooseImageSource => '选择相机或相册中的图片';

  @override
  String get chatInputNoVisionSupport => '不可用：所选模型没有已验证的视觉支持';

  @override
  String get chatInputAttachTextFile => '附加文本文件';

  @override
  String get chatInputUsePromptTemplate => '使用提示词模板';

  @override
  String get chatInputEnhancePrompt => '优化提示词';

  @override
  String get chatInputSelectEnhancerHint => '请先在设置中选择优化模型';

  @override
  String get chatInputEditingMessage => '正在编辑消息';

  @override
  String chatInputAttachedFile(String name) {
    return '已附加文件 $name';
  }

  @override
  String get chatInputHintEnhancing => '正在优化提示词...';

  @override
  String get chatInputHintMessage => '给 Pocket LLM 发送消息...';

  @override
  String get chatInputSelectPersona => '选择角色';

  @override
  String chatInputActivePersona(String name) {
    return '当前角色：$name';
  }

  @override
  String get chatInputMoreActions => '更多消息操作';

  @override
  String get chatInputAddImageTitle => '添加图片';

  @override
  String get chatInputImageNotVerified => '此模型未验证支持图片输入';

  @override
  String get chatInputAttachFile => '附加文件';

  @override
  String get chatInputTemplates => '模板';

  @override
  String get chatInputListening => '正在聆听...';

  @override
  String get chatInputVoiceInput => '语音输入';

  @override
  String get chatInputWebSearchEnabled => '网页搜索已开启';

  @override
  String get chatInputWebSearchDisabled => '网页搜索已关闭';

  @override
  String get chatInputStopGenerating => '停止生成';

  @override
  String get chatInputSendShortcut => '发送 (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => '关于 AI 的局限性';

  @override
  String get chatInputAiLimitationsTitle => 'AI 的局限性';

  @override
  String get chatInputAiLimitationsBody =>
      'PocketLLM 可以在你的设备上运行兼容模型，或使用你配置的端点。模型可能会出错或编造事实，重要内容请自行核实。';

  @override
  String get chatInputGotIt => '知道了';

  @override
  String get chatInputAiDisclaimer => 'AI 可能会出错，重要信息请核实。';

  @override
  String get chatInputSelectAiPersona => '选择 AI 角色';

  @override
  String get chatInputManage => '管理';

  @override
  String get chatMenuMoreOptions => '更多选项';

  @override
  String get chatMenuVoice => '语音对话';

  @override
  String get chatMenuChatSettings => '对话设置';

  @override
  String get chatMenuMedia => '此对话中的媒体';

  @override
  String get chatMenuAppSettings => '应用设置';

  @override
  String get chatMenuUnload => '从内存中卸载模型';

  @override
  String get chatBodyScrollToBottom => '滚动到底部';

  @override
  String get chatBodyNoModelReady => '暂无可用模型';

  @override
  String get chatBodyDisconnectedBody => '下载设备端模型，或连接 Ollama 或兼容 OpenAI 的服务器。';

  @override
  String get chatBodyGetModel => '获取模型';

  @override
  String get chatBodyConnectServer => '连接服务器';

  @override
  String get chatBodySetupGuide => '设置指南';

  @override
  String get chatBodyRemoteModel => '远程模型';

  @override
  String chatBodyGreetingNamed(String name) {
    return '你好，$name，想聊点什么？';
  }

  @override
  String get chatBodyGreeting => '你好，想聊点什么？';

  @override
  String get chatBodyOnThisPhone => '在此手机上';

  @override
  String get chatBodyYourServer => '你的服务器';

  @override
  String get chatBodyLoadingModel => '*正在加载模型，请稍候...*';

  @override
  String get historySearchHint => '搜索对话...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 项',
      one: '已选择 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => '对话历史';

  @override
  String get historyCancelSelection => '取消选择';

  @override
  String get historyTagSelected => '为所选对话添加标签';

  @override
  String get historyArchiveSelected => '归档所选对话';

  @override
  String get historyExportSelected => '导出所选对话';

  @override
  String get historyDeleteSelected => '删除所选对话';

  @override
  String get historySearchChats => '搜索对话';

  @override
  String get historyFilterChats => '筛选对话';

  @override
  String get historyArchivedChats => '已归档的对话';

  @override
  String get historyManageChats => '管理对话';

  @override
  String get historyDeselectAll => '取消全选';

  @override
  String get historySelectAll => '全选';

  @override
  String historyModelFilter(String model) {
    return '模型：$model';
  }

  @override
  String historyTagFilter(String tag) {
    return '标签：$tag';
  }

  @override
  String historyAfterFilter(String date) {
    return '之后：$date';
  }

  @override
  String get historyNoResultsTitle => '未找到结果';

  @override
  String get historyNoResultsSubtitle => '请尝试调整搜索关键词或筛选条件';

  @override
  String get historyNoChatTitle => '暂无对话记录';

  @override
  String get historyNoChatSubtitle => '开始新对话吧';

  @override
  String get historyStartNewChat => '开始新对话';

  @override
  String get historyNoActiveTitle => '暂无活跃对话';

  @override
  String get historyNoActiveSubtitle => '所有对话都已归档';

  @override
  String get historyViewArchived => '查看已归档';

  @override
  String get historyPinned => '已置顶';

  @override
  String get historyRecent => '最近';

  @override
  String get historyNewChat => '新建对话';

  @override
  String get historyFilterTitle => '筛选对话';

  @override
  String get historyDateRange => '日期范围';

  @override
  String get historyAnytime => '不限时间';

  @override
  String get historyLast7Days => '最近 7 天';

  @override
  String get historyLast30Days => '最近 30 天';

  @override
  String get historyModelLabel => '模型';

  @override
  String get historyAllModels => '所有模型';

  @override
  String get historyTagLabel => '标签';

  @override
  String get historyAllTags => '所有标签';

  @override
  String get historyApply => '应用';

  @override
  String get historyChatOptions => '对话选项';

  @override
  String get historyUnpinChat => '取消置顶';

  @override
  String get historyPinChat => '置顶对话';

  @override
  String get historyChatUnpinned => '已取消置顶';

  @override
  String get historyChatPinned => '已置顶';

  @override
  String get historyArchiveChat => '归档对话';

  @override
  String get historyChatArchived => '已归档';

  @override
  String get historyManageTags => '管理标签';

  @override
  String get historyRenameChat => '重命名对话';

  @override
  String get historyDeleteChat => '删除对话';

  @override
  String get historyChatTitleLabel => '对话标题';

  @override
  String get historySave => '保存';

  @override
  String get historyDeleteChatTitle => '删除对话？';

  @override
  String get historyDeleteChatBody => '此对话将被永久删除。';

  @override
  String get historyDelete => '删除';

  @override
  String get historyChatDeleted => '对话已删除！';

  @override
  String get historyDeleteSelectedTitle => '删除所选对话？';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个对话？此操作无法撤销。',
      one: '删除 $count 个对话？此操作无法撤销。',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => '全部删除';

  @override
  String get historyChatsDeleted => '对话已成功删除！';

  @override
  String get historySelectedChatsArchived => '所选对话已归档';

  @override
  String get historyTagSelectedTitle => '为所选对话添加标签';

  @override
  String get historyTagNameLabel => '标签名称';

  @override
  String get historySuggestions => '建议';

  @override
  String get historyRemoveTag => '移除标签';

  @override
  String get historyAddTag => '添加标签';

  @override
  String historyTagAdded(String tag) {
    return '已将标签“$tag”添加到对话';
  }

  @override
  String historyTagRemoved(String tag) {
    return '已从对话移除标签“$tag”';
  }

  @override
  String get historyOpenChat => '打开对话';

  @override
  String get onboardingWelcomeTitle => '欢迎使用 PocketLLM';

  @override
  String get onboardingWelcomeBody =>
      '一款本地优先的助手，网络连接由你掌控。\n\n可在此手机上运行模型，或连接你选择的 Ollama 或兼容 OpenAI 的服务器。可选的在线功能始终由你决定。';

  @override
  String get onboardingSetupTitle => '设置与对话';

  @override
  String get onboardingSetupBody =>
      '选择经过验证的设备端模型，或连接到受信任电脑上的 Ollama 服务器。Android/Termux 版本属于实验性功能，Ollama 不提供官方支持。\n\n你可以通过不同的模型、系统提示词和主题来定制体验。';

  @override
  String get onboardingPrivacyTitle => '隐私与连接控制';

  @override
  String get onboardingPrivacyBody => '根据你的隐私标准配置网络权限，所有设置都可以稍后调整。';

  @override
  String get onboardingAutoUpdateTitle => '自动检查 GitHub 更新？';

  @override
  String get onboardingAutoUpdateBody => '连接 api.github.com 检查新版本。（默认关闭）';

  @override
  String get onboardingOnlineModelsTitle => '允许可选的在线模型浏览？';

  @override
  String get onboardingOnlineModelsBody => '支持在 Hugging Face 上搜索可下载的 GGUF 模型。';

  @override
  String get onboardingStrictOfflineTitle => '启用严格离线模式';

  @override
  String get onboardingStrictOfflineBody => '在应用层面阻止所有非本地回环的网络请求。';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingNext => '下一步';

  @override
  String get setupTitle => '获取你的第一个模型';

  @override
  String get setupIntro => '模型就是 AI 本身。可在此手机上运行，或连接你控制的服务器，随时都可以切换。';

  @override
  String get setupNoFitMessage => '目录中没有适配本机内存和存储空间的模型。你仍可使用自己的服务器或导入 GGUF 文件。';

  @override
  String setupCatalogError(String error) {
    return '无法加载模型目录：$error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '下载 $name？';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '从 Hugging Face 下载 $sizeMb MB，核对其公布的大小和 SHA-256，然后私密存储在此手机上。若使用计费流量，建议连接 Wi-Fi。\n\n许可证：$license。';
  }

  @override
  String get setupLicenseNotSupplied => '目录元数据未提供';

  @override
  String get setupDiscoveryOffTitle => '模型发现已关闭';

  @override
  String get setupDiscoveryOffBody =>
      '严格离线模式或在线模型浏览开关已开启，因此不会访问模型目录。返回上一步修改，或在下方导入 GGUF 文件、使用你自己的服务器。';

  @override
  String get setupFindTitle => '查找适合此手机的模型';

  @override
  String get setupFindBody =>
      'PocketLLM 会检查可用内存和存储空间，列出可能适合的模型。选择后会从 Hugging Face 下载，不会发送任何个人数据。';

  @override
  String get setupFindModels => '查找模型';

  @override
  String get setupCheckingDevice => '正在检查设备和模型目录…';

  @override
  String get setupCouldNotLoad => '无法加载模型';

  @override
  String get setupUnknownError => '未知错误。';

  @override
  String get setupTryAgain => '重试';

  @override
  String get setupHeadsUp => '请注意';

  @override
  String setupDownloading(String name) {
    return '正在下载 $name';
  }

  @override
  String get setupModelGeneric => '模型';

  @override
  String get setupProgressStarting => '正在开始…';

  @override
  String setupProgress(
      String phase, String percent, String downloaded, String total) {
    return '$phase · $percent% · 已下载 $downloaded / $total MB';
  }

  @override
  String get setupCancelDownload => '取消下载';

  @override
  String setupInstalled(String name) {
    return '$name 已就绪';
  }

  @override
  String get setupModelFallbackTitle => '模型';

  @override
  String get setupInstalledBody =>
      '已安装并设为默认模型。点击“开始使用”打开对话，首次回复会加载模型，可能需要一点时间。';

  @override
  String get setupUnknown => '未知';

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
    return '$size · $license · $badge，尚未在此设备上完成加载测试';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return '下载 $name';
  }

  @override
  String get setupOtherWays => '其他启动方式';

  @override
  String get setupOwnServerTitle => '使用我自己的 Ollama 或兼容服务器';

  @override
  String get setupOwnServerSubtitle => '在隐私与网络设置中填写地址';

  @override
  String get setupImportGguf => '导入我已有的 GGUF 文件';

  @override
  String get setupDecideLater => '稍后再决定';

  @override
  String get setupDecideLaterSubtitle => '需要模型时，对话会引导你';

  @override
  String setupDownloadFailed(String error) {
    return '下载未完成：$error。未安装任何内容，你可以重试或选择其他模型。';
  }

  @override
  String get setupDownload => '下载';

  @override
  String setupDeviceSummary(
      String totalRam, String freeRam, String freeStorage) {
    return '此设备：$totalRam 内存（可用 $freeRam），$freeStorage 可用存储。';
  }

  @override
  String get setupPhaseDownloading => '下载中';

  @override
  String get skillDetailsTitle => '技能详情';

  @override
  String get skillNotFound => '未找到技能';

  @override
  String get skillDescription => '描述';

  @override
  String get skillSource => '来源';

  @override
  String get skillActive => '已启用并运行';

  @override
  String get skillDisabled => '已禁用／已暂停';

  @override
  String get skillInstructions => '技能说明';
}
