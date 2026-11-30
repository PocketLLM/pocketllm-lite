// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'PocketLLM Lite';

  @override
  String get chatSettings => 'Ajustes de Chat';

  @override
  String get enableTools => 'Herramientas de Agente Nativas';

  @override
  String get enableRag => 'Base de Conocimiento (RAG)';

  @override
  String get temperature => 'Temperatura';

  @override
  String get topP => 'Top P';

  @override
  String get systemPrompt => 'Fórmula del Sistema';

  @override
  String get applyChanges => 'Aplicar Cambios';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deleteMessage => 'Eliminar Mensaje';

  @override
  String get clearChat => 'Limpiar Conversación';

  @override
  String get settings => 'Ajustes';

  @override
  String get benchmarks => 'Rendimiento';

  @override
  String get history => 'Historial';

  @override
  String get chat => 'Chat';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystemDefault => 'Idioma del dispositivo';

  @override
  String get languageUnreviewed => 'Traducción aún no revisada';

  @override
  String get languageCoverageNote =>
      'Por ahora solo una parte de la app está traducida. Lo que no tiene traducción se muestra en inglés.';

  @override
  String get modelSetupTitle => 'Consigue tu primer modelo';

  @override
  String get chatInputAttachImageTitle => 'Adjuntar imagen';

  @override
  String get chatInputCamera => 'Cámara';

  @override
  String get chatInputGallery => 'Galería';

  @override
  String get chatInputFileTooLarge =>
      'Archivo demasiado grande. Límite de 200KB.';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'Mensaje demasiado largo. Limita el texto a $maxLength caracteres.';
  }

  @override
  String get chatInputNoImageCapability =>
      'El modelo seleccionado no tiene capacidad de entrada de imágenes verificada.';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama no conectado';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Asegúrate de que Ollama esté en ejecución y conectado. Revisa la configuración e inténtalo de nuevo.';

  @override
  String get chatInputSetupGuide => 'Guía de configuración';

  @override
  String get chatInputCannotEnhance =>
      'No se puede mejorar el mensaje: Ollama no está conectado';

  @override
  String get chatInputSelectEnhancer =>
      'Selecciona primero un modelo de mejora de prompts en Ajustes.';

  @override
  String get chatInputPromptEnhanced => '¡Prompt mejorado!';

  @override
  String get chatInputEnhancementFailed =>
      'Error al mejorar: revisa el modelo seleccionado y el entorno de ejecución';

  @override
  String get chatInputTavilyKeyTitle => 'Se requiere la clave API de Tavily';

  @override
  String get chatInputTavilyKeyBody =>
      'La búsqueda web requiere una clave API de Tavily. Ve a Ajustes para configurarla.';

  @override
  String get chatInputWebSearchUnavailableTitle => 'Búsqueda web no disponible';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'Todos los proveedores de búsqueda web están desactivados. Abre Ajustes › Búsqueda web para activar uno gratuito o añadir una clave.';

  @override
  String get chatInputAddImage => 'Añadir imagen';

  @override
  String get chatInputChooseImageSource =>
      'Elige una imagen de la cámara o la galería';

  @override
  String get chatInputNoVisionSupport =>
      'No disponible: el modelo seleccionado no admite visión de forma verificada';

  @override
  String get chatInputAttachTextFile => 'Adjuntar archivo de texto';

  @override
  String get chatInputUsePromptTemplate => 'Usar plantilla de prompt';

  @override
  String get chatInputEnhancePrompt => 'Mejorar prompt';

  @override
  String get chatInputSelectEnhancerHint =>
      'Selecciona primero un modelo mejorador en Ajustes';

  @override
  String get chatInputEditingMessage => 'Editando mensaje';

  @override
  String chatInputAttachedFile(String name) {
    return 'Archivo adjunto $name';
  }

  @override
  String get chatInputHintEnhancing => 'Mejorando el prompt...';

  @override
  String get chatInputHintMessage => 'Mensaje para Pocket LLM...';

  @override
  String get chatInputSelectPersona => 'Seleccionar persona';

  @override
  String chatInputActivePersona(String name) {
    return 'Persona activa: $name';
  }

  @override
  String get chatInputMoreActions => 'Más acciones para el mensaje';

  @override
  String get chatInputAddImageTitle => 'Añadir imagen';

  @override
  String get chatInputImageNotVerified =>
      'No se ha verificado la entrada de imágenes para este modelo';

  @override
  String get chatInputAttachFile => 'Adjuntar archivo';

  @override
  String get chatInputTemplates => 'Plantillas';

  @override
  String get chatInputListening => 'Escuchando...';

  @override
  String get chatInputVoiceInput => 'Entrada de voz';

  @override
  String get chatInputWebSearchEnabled => 'Búsqueda web activada';

  @override
  String get chatInputWebSearchDisabled => 'Búsqueda web desactivada';

  @override
  String get chatInputStopGenerating => 'Detener generación';

  @override
  String get chatInputSendShortcut => 'Enviar (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'Sobre las limitaciones de AI';

  @override
  String get chatInputAiLimitationsTitle => 'Limitaciones de AI';

  @override
  String get chatInputAiLimitationsBody =>
      'PocketLLM puede ejecutar modelos compatibles en tu dispositivo o usar los endpoints que configures. Los modelos pueden cometer errores o inventar datos. Verifica lo importante.';

  @override
  String get chatInputGotIt => 'Entendido';

  @override
  String get chatInputAiDisclaimer =>
      'AI puede cometer errores. Verifica la información importante.';

  @override
  String get chatInputSelectAiPersona => 'Seleccionar persona de AI';

  @override
  String get chatInputManage => 'Gestionar';

  @override
  String get chatMenuMoreOptions => 'Más opciones';

  @override
  String get chatMenuVoice => 'Conversación por voz';

  @override
  String get chatMenuChatSettings => 'Ajustes del chat';

  @override
  String get chatMenuMedia => 'Multimedia en este chat';

  @override
  String get chatMenuAppSettings => 'Ajustes de la app';

  @override
  String get chatMenuUnload => 'Liberar modelo de la memoria';

  @override
  String get chatBodyScrollToBottom => 'Desplazarse al final';

  @override
  String get chatBodyNoModelReady => 'No hay ningún modelo listo';

  @override
  String get chatBodyDisconnectedBody =>
      'Descarga un modelo para el dispositivo o conecta un servidor compatible con Ollama u OpenAI.';

  @override
  String get chatBodyGetModel => 'Obtener un modelo';

  @override
  String get chatBodyConnectServer => 'Conectar un servidor';

  @override
  String get chatBodySetupGuide => 'Guía de configuración';

  @override
  String get chatBodyRemoteModel => 'Modelo remoto';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'Hola $name, ¿qué tienes en mente?';
  }

  @override
  String get chatBodyGreeting => 'Hola, ¿qué tienes en mente?';

  @override
  String get chatBodyOnThisPhone => 'En este teléfono';

  @override
  String get chatBodyYourServer => 'Tu servidor';

  @override
  String get chatBodyLoadingModel => '*Cargando modelo, espera...*';

  @override
  String get historySearchHint => 'Buscar chats...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '$count seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'Historial de chats';

  @override
  String get historyCancelSelection => 'Cancelar selección';

  @override
  String get historyTagSelected => 'Etiquetar chats seleccionados';

  @override
  String get historyArchiveSelected => 'Archivar chats seleccionados';

  @override
  String get historyExportSelected => 'Exportar chats seleccionados';

  @override
  String get historyDeleteSelected => 'Eliminar chats seleccionados';

  @override
  String get historySearchChats => 'Buscar chats';

  @override
  String get historyFilterChats => 'Filtrar chats';

  @override
  String get historyArchivedChats => 'Chats archivados';

  @override
  String get historyManageChats => 'Gestionar chats';

  @override
  String get historyDeselectAll => 'Deseleccionar todo';

  @override
  String get historySelectAll => 'Seleccionar todo';

  @override
  String historyModelFilter(String model) {
    return 'Modelo: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'Etiqueta: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return 'Después de: $date';
  }

  @override
  String get historyNoResultsTitle => 'No se encontraron resultados';

  @override
  String get historyNoResultsSubtitle =>
      'Intenta ajustar la búsqueda o los filtros';

  @override
  String get historyNoChatTitle => 'No hay historial de chats';

  @override
  String get historyNoChatSubtitle => 'Inicia una conversación para empezar';

  @override
  String get historyStartNewChat => 'Iniciar nuevo chat';

  @override
  String get historyNoActiveTitle => 'No hay chats activos';

  @override
  String get historyNoActiveSubtitle => 'Todos tus chats están archivados';

  @override
  String get historyViewArchived => 'Ver archivados';

  @override
  String get historyPinned => 'Fijados';

  @override
  String get historyRecent => 'Recientes';

  @override
  String get historyNewChat => 'Nuevo chat';

  @override
  String get historyFilterTitle => 'Filtrar chats';

  @override
  String get historyDateRange => 'Rango de fechas';

  @override
  String get historyAnytime => 'Cualquier momento';

  @override
  String get historyLast7Days => 'Últimos 7 días';

  @override
  String get historyLast30Days => 'Últimos 30 días';

  @override
  String get historyModelLabel => 'Modelo';

  @override
  String get historyAllModels => 'Todos los modelos';

  @override
  String get historyTagLabel => 'Etiqueta';

  @override
  String get historyAllTags => 'Todas las etiquetas';

  @override
  String get historyApply => 'Aplicar';

  @override
  String get historyChatOptions => 'Opciones del chat';

  @override
  String get historyUnpinChat => 'Desfijar chat';

  @override
  String get historyPinChat => 'Fijar chat';

  @override
  String get historyChatUnpinned => 'Chat desfijado';

  @override
  String get historyChatPinned => 'Chat fijado';

  @override
  String get historyArchiveChat => 'Archivar chat';

  @override
  String get historyChatArchived => 'Chat archivado';

  @override
  String get historyManageTags => 'Gestionar etiquetas';

  @override
  String get historyRenameChat => 'Renombrar chat';

  @override
  String get historyDeleteChat => 'Eliminar chat';

  @override
  String get historyChatTitleLabel => 'Título del chat';

  @override
  String get historySave => 'Guardar';

  @override
  String get historyDeleteChatTitle => '¿Eliminar chat?';

  @override
  String get historyDeleteChatBody => 'Este chat se eliminará permanentemente.';

  @override
  String get historyDelete => 'Eliminar';

  @override
  String get historyChatDeleted => '¡Chat eliminado!';

  @override
  String get historyDeleteSelectedTitle => '¿Eliminar seleccionados?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count chats? Esta acción no se puede deshacer.',
      one: '¿Eliminar $count chat? Esta acción no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'Eliminar todo';

  @override
  String get historyChatsDeleted => '¡Chats eliminados correctamente!';

  @override
  String get historySelectedChatsArchived => 'Chats seleccionados archivados';

  @override
  String get historyTagSelectedTitle => 'Etiquetar chats seleccionados';

  @override
  String get historyTagNameLabel => 'Nombre de la etiqueta';

  @override
  String get historySuggestions => 'Sugerencias';

  @override
  String get historyRemoveTag => 'Quitar etiqueta';

  @override
  String get historyAddTag => 'Añadir etiqueta';

  @override
  String historyTagAdded(String tag) {
    return 'Etiqueta \"$tag\" añadida a los chats';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'Etiqueta \"$tag\" eliminada de los chats';
  }

  @override
  String get historyOpenChat => 'Abrir chat';

  @override
  String get onboardingWelcomeTitle => 'Bienvenido a PocketLLM';

  @override
  String get onboardingWelcomeBody =>
      'Un asistente que funciona primero en local, con controles de red claros.\n\nEjecuta modelos en este teléfono o conecta un servidor Ollama o compatible con OpenAI de tu elección. Las funciones opcionales en línea siguen bajo tu control.';

  @override
  String get onboardingSetupTitle => 'Configuración y chat';

  @override
  String get onboardingSetupBody =>
      'Elige un modelo verificado para el dispositivo o conecta a un servidor Ollama en un equipo de confianza. Las compilaciones para Android/Termux son experimentales y Ollama no las admite oficialmente.\n\nPersonaliza tu experiencia con distintos modelos, mensajes del sistema y temas.';

  @override
  String get onboardingPrivacyTitle => 'Privacidad y controles de conexión';

  @override
  String get onboardingPrivacyBody =>
      'Configura los permisos de red según tus estándares de privacidad. Todos los ajustes se pueden cambiar más tarde.';

  @override
  String get onboardingAutoUpdateTitle =>
      '¿Buscar actualizaciones en GitHub automáticamente?';

  @override
  String get onboardingAutoUpdateBody =>
      'Se conecta a api.github.com para buscar nuevas versiones. (Predeterminado: desactivado)';

  @override
  String get onboardingOnlineModelsTitle =>
      '¿Permitir la búsqueda opcional de modelos en línea?';

  @override
  String get onboardingOnlineModelsBody =>
      'Permite buscar en Hugging Face modelos GGUF descargables.';

  @override
  String get onboardingStrictOfflineTitle =>
      'Activar modo sin conexión estricto';

  @override
  String get onboardingStrictOfflineBody =>
      'Bloquea todas las llamadas de red que no sean loopback a nivel de aplicación.';

  @override
  String get onboardingGetStarted => 'Empezar';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get setupTitle => 'Obtén tu primer modelo';

  @override
  String get setupIntro =>
      'Un modelo es la AI en sí. Ejecuta uno en este teléfono o conecta un servidor que controles. Puedes cambiarlo en cualquier momento.';

  @override
  String get setupNoFitMessage =>
      'Ningún modelo del catálogo se ajusta a la memoria y el almacenamiento detectados en este dispositivo. Todavía puedes usar tu propio servidor o importar un archivo GGUF.';

  @override
  String setupCatalogError(String error) {
    return 'No se pudo cargar el catálogo de modelos: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '¿Descargar $name?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '$sizeMb MB de Hugging Face, verificados con el tamaño publicado y SHA-256, y guardados de forma privada en este teléfono. Usa Wi-Fi si tienes una conexión con límite de datos.\n\nLicencia: $license.';
  }

  @override
  String get setupLicenseNotSupplied =>
      'no indicada en los metadatos del catálogo';

  @override
  String get setupDiscoveryOffTitle =>
      'La búsqueda de modelos está desactivada';

  @override
  String get setupDiscoveryOffBody =>
      'El modo sin conexión estricto o el interruptor de búsqueda de modelos en línea está activado, por lo que no se contactará al catálogo. Vuelve un paso para cambiarlo, importa un archivo GGUF o usa tu propio servidor más abajo.';

  @override
  String get setupFindTitle => 'Encuentra un modelo para este teléfono';

  @override
  String get setupFindBody =>
      'PocketLLM comprueba tu memoria y almacenamiento libres y muestra los modelos que deberían caber. Al elegir uno se descarga de Hugging Face; no se envían datos personales.';

  @override
  String get setupFindModels => 'Buscar modelos';

  @override
  String get setupCheckingDevice => 'Comprobando el dispositivo y el catálogo…';

  @override
  String get setupCouldNotLoad => 'No se pudieron cargar los modelos';

  @override
  String get setupUnknownError => 'Error desconocido.';

  @override
  String get setupTryAgain => 'Reintentar';

  @override
  String get setupHeadsUp => 'Ten en cuenta';

  @override
  String setupDownloading(String name) {
    return 'Descargando $name';
  }

  @override
  String get setupModelGeneric => 'modelo';

  @override
  String get setupProgressStarting => 'Iniciando…';

  @override
  String setupProgress(
      String phase, String percent, String downloaded, String total) {
    return '$phase · $percent% · $downloaded de $total MB';
  }

  @override
  String get setupCancelDownload => 'Cancelar descarga';

  @override
  String setupInstalled(String name) {
    return '$name está listo';
  }

  @override
  String get setupModelFallbackTitle => 'Modelo';

  @override
  String get setupInstalledBody =>
      'Está instalado y configurado como predeterminado. Pulsa Empezar para abrir el chat. La primera respuesta carga el modelo y puede tardar un momento.';

  @override
  String get setupUnknown => 'desconocido';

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
    return '$size · $license · $badge, todavía no probado en este dispositivo';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return 'Descargar $name';
  }

  @override
  String get setupOtherWays => 'Otras formas de empezar';

  @override
  String get setupOwnServerTitle =>
      'Usar mi propio servidor Ollama o compatible';

  @override
  String get setupOwnServerSubtitle =>
      'Configura la dirección en Privacidad y red';

  @override
  String get setupImportGguf => 'Importar un archivo GGUF que ya tengo';

  @override
  String get setupDecideLater => 'Decidir más tarde';

  @override
  String get setupDecideLaterSubtitle =>
      'El chat te guiará cuando necesites un modelo';

  @override
  String setupDownloadFailed(String error) {
    return 'La descarga no se completó: $error. No se instaló nada; puedes reintentarlo o elegir otro modelo.';
  }

  @override
  String get setupDownload => 'Descargar';

  @override
  String setupDeviceSummary(
      String totalRam, String freeRam, String freeStorage) {
    return 'Este dispositivo: $totalRam RAM ($freeRam libres), $freeStorage de almacenamiento libre.';
  }

  @override
  String get setupPhaseDownloading => 'Descargando';

  @override
  String get skillDetailsTitle => 'Detalles de la habilidad';

  @override
  String get skillNotFound => 'Habilidad no encontrada';

  @override
  String get skillDescription => 'Descripción';

  @override
  String get skillSource => 'Fuente';

  @override
  String get skillActive => 'Activa y en ejecución';

  @override
  String get skillDisabled => 'Desactivada / en pausa';

  @override
  String get skillInstructions => 'Instrucciones de la habilidad';
}
