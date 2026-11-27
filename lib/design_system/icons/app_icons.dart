import 'package:flutter/material.dart';

import '../../core/widgets/pulso/pulso_icon_data.g.dart';
import 'app_icon_spec.dart';

/// Every icon the app draws, by name. This is the single place to change an
/// icon: swap the Material icon, or the animated `pulso:` key, and the whole
/// app follows. An entry without `pulso:` always draws the Material icon.
///
/// Names mirror the Material icon they replaced so they are easy to find.
abstract final class AppIcons {
  static const accessTimeFilledRounded =
      AppIconSpec(Icons.access_time_filled_rounded);
  static const add = AppIconSpec(Icons.add, pulso: PulsoIcons.plus);
  static const addCircleOutlineRounded =
      AppIconSpec(Icons.add_circle_outline_rounded, pulso: PulsoIcons.plus);
  static const addCommentOutlined = AppIconSpec(Icons.add_comment_outlined);
  static const addRounded =
      AppIconSpec(Icons.add_rounded, pulso: PulsoIcons.plus);
  static const apiRounded = AppIconSpec(Icons.api_rounded);
  static const archive = AppIconSpec(Icons.archive);
  static const archiveOutlined = AppIconSpec(Icons.archive_outlined);
  static const arrowBack =
      AppIconSpec(Icons.arrow_back, pulso: PulsoIcons.arrowLeft);
  static const arrowBackRounded =
      AppIconSpec(Icons.arrow_back_rounded, pulso: PulsoIcons.arrowLeft);
  static const arrowDropDown = AppIconSpec(Icons.arrow_drop_down);
  static const arrowForwardRounded = AppIconSpec(Icons.arrow_forward_rounded);
  static const assignmentOutlined = AppIconSpec(Icons.assignment_outlined);
  static const attachFileRounded =
      AppIconSpec(Icons.attach_file_rounded, pulso: PulsoIcons.paperclip);
  static const audioFile = AppIconSpec(Icons.audio_file);
  static const autoAwesome =
      AppIconSpec(Icons.auto_awesome, pulso: PulsoIcons.sparkles);
  static const autoAwesomeRounded =
      AppIconSpec(Icons.auto_awesome_rounded, pulso: PulsoIcons.sparkles);
  static const barChartOutlined = AppIconSpec(Icons.bar_chart_outlined);
  static const bolt = AppIconSpec(Icons.bolt, pulso: PulsoIcons.zap);
  static const boltRounded =
      AppIconSpec(Icons.bolt_rounded, pulso: PulsoIcons.zap);
  static const bookOutlined = AppIconSpec(Icons.book_outlined);
  static const brokenImage = AppIconSpec(Icons.broken_image);
  static const bugReportOutlined = AppIconSpec(Icons.bug_report_outlined);
  static const cameraAlt =
      AppIconSpec(Icons.camera_alt, pulso: PulsoIcons.camera);
  static const cameraAltRounded =
      AppIconSpec(Icons.camera_alt_rounded, pulso: PulsoIcons.camera);
  static const cancelRounded = AppIconSpec(Icons.cancel_rounded);
  static const check = AppIconSpec(Icons.check, pulso: PulsoIcons.check);
  static const checkCircle =
      AppIconSpec(Icons.check_circle, pulso: PulsoIcons.circleCheck);
  static const checkCircleOutlineRounded = AppIconSpec(
      Icons.check_circle_outline_rounded,
      pulso: PulsoIcons.circleCheck);
  static const checkCircleRounded =
      AppIconSpec(Icons.check_circle_rounded, pulso: PulsoIcons.circleCheck);
  static const checkRounded =
      AppIconSpec(Icons.check_rounded, pulso: PulsoIcons.check);
  static const checklist = AppIconSpec(Icons.checklist);
  static const chevronRight =
      AppIconSpec(Icons.chevron_right, pulso: PulsoIcons.chevronRight);
  static const chevronRightRounded =
      AppIconSpec(Icons.chevron_right_rounded, pulso: PulsoIcons.chevronRight);
  static const clear = AppIconSpec(Icons.clear, pulso: PulsoIcons.x);
  static const close = AppIconSpec(Icons.close, pulso: PulsoIcons.x);
  static const closeRounded =
      AppIconSpec(Icons.close_rounded, pulso: PulsoIcons.x);
  static const cloudDownloadOutlined =
      AppIconSpec(Icons.cloud_download_outlined);
  static const cloudOffRounded =
      AppIconSpec(Icons.cloud_off_rounded, pulso: PulsoIcons.wifiOff);
  static const cloudOutlined = AppIconSpec(Icons.cloud_outlined);
  static const code = AppIconSpec(Icons.code);
  static const colorizeOutlined = AppIconSpec(Icons.colorize_outlined);
  static const compareArrowsRounded = AppIconSpec(Icons.compare_arrows_rounded);
  static const copyRounded =
      AppIconSpec(Icons.copy_rounded, pulso: PulsoIcons.copy);
  static const delete = AppIconSpec(Icons.delete, pulso: PulsoIcons.trash);
  static const deleteForeverRounded =
      AppIconSpec(Icons.delete_forever_rounded, pulso: PulsoIcons.trash);
  static const deleteOutline =
      AppIconSpec(Icons.delete_outline, pulso: PulsoIcons.trash);
  static const deleteOutlineRounded =
      AppIconSpec(Icons.delete_outline_rounded, pulso: PulsoIcons.trash);
  static const deleteSweepOutlined = AppIconSpec(Icons.delete_sweep_outlined);
  static const deleteSweepRounded = AppIconSpec(Icons.delete_sweep_rounded);
  static const description =
      AppIconSpec(Icons.description, pulso: PulsoIcons.fileText);
  static const descriptionOutlined =
      AppIconSpec(Icons.description_outlined, pulso: PulsoIcons.fileText);
  static const dnsRounded =
      AppIconSpec(Icons.dns_rounded, pulso: PulsoIcons.database);
  static const download =
      AppIconSpec(Icons.download, pulso: PulsoIcons.download);
  static const downloadForOffline = AppIconSpec(Icons.download_for_offline);
  static const downloadOutlined =
      AppIconSpec(Icons.download_outlined, pulso: PulsoIcons.download);
  static const downloadRounded =
      AppIconSpec(Icons.download_rounded, pulso: PulsoIcons.download);
  static const edit = AppIconSpec(Icons.edit, pulso: PulsoIcons.pencil);
  static const editNote =
      AppIconSpec(Icons.edit_note, pulso: PulsoIcons.notebookPen);
  static const editOutlined =
      AppIconSpec(Icons.edit_outlined, pulso: PulsoIcons.pencil);
  static const editRounded =
      AppIconSpec(Icons.edit_rounded, pulso: PulsoIcons.pencil);
  static const emojiEventsRounded = AppIconSpec(Icons.emoji_events_rounded);
  static const errorOutline =
      AppIconSpec(Icons.error_outline, pulso: PulsoIcons.circleAlert);
  static const errorOutlineRounded =
      AppIconSpec(Icons.error_outline_rounded, pulso: PulsoIcons.circleAlert);
  static const expandMoreRounded =
      AppIconSpec(Icons.expand_more_rounded, pulso: PulsoIcons.chevronDown);
  static const exploreRounded = AppIconSpec(Icons.explore_rounded);
  static const extensionRounded = AppIconSpec(Icons.extension_rounded);
  static const faceRetouchingNatural =
      AppIconSpec(Icons.face_retouching_natural);
  static const favorite = AppIconSpec(Icons.favorite, pulso: PulsoIcons.heart);
  static const fileOpenRounded = AppIconSpec(Icons.file_open_rounded);
  static const filterList = AppIconSpec(Icons.filter_list);
  static const folderOpen =
      AppIconSpec(Icons.folder_open, pulso: PulsoIcons.folder);
  static const folderOpenRounded =
      AppIconSpec(Icons.folder_open_rounded, pulso: PulsoIcons.folder);
  static const fontDownloadOffRounded =
      AppIconSpec(Icons.font_download_off_rounded);
  static const forumOutlined = AppIconSpec(Icons.forum_outlined);
  static const gavelOutlined = AppIconSpec(Icons.gavel_outlined);
  static const graphicEqRounded = AppIconSpec(Icons.graphic_eq_rounded);
  static const helpOutline = AppIconSpec(Icons.help_outline);
  static const helpOutlineRounded = AppIconSpec(Icons.help_outline_rounded);
  static const history =
      AppIconSpec(Icons.history, pulso: PulsoIcons.rotateCcw);
  static const historyRounded =
      AppIconSpec(Icons.history_rounded, pulso: PulsoIcons.rotateCcw);
  static const historyToggleOff = AppIconSpec(Icons.history_toggle_off);
  static const hubOutlined = AppIconSpec(Icons.hub_outlined);
  static const image = AppIconSpec(Icons.image, pulso: PulsoIcons.image);
  static const imageOutlined =
      AppIconSpec(Icons.image_outlined, pulso: PulsoIcons.image);
  static const infoOutline =
      AppIconSpec(Icons.info_outline, pulso: PulsoIcons.info);
  static const infoOutlineRounded =
      AppIconSpec(Icons.info_outline_rounded, pulso: PulsoIcons.info);
  static const iosShareRounded = AppIconSpec(Icons.ios_share_rounded);
  static const keyRounded = AppIconSpec(Icons.key_rounded);
  static const keyboardArrowDownRounded = AppIconSpec(
      Icons.keyboard_arrow_down_rounded,
      pulso: PulsoIcons.chevronDown);
  static const label = AppIconSpec(Icons.label, pulso: PulsoIcons.tag);
  static const labelOutline =
      AppIconSpec(Icons.label_outline, pulso: PulsoIcons.tag);
  static const languageRounded =
      AppIconSpec(Icons.language_rounded, pulso: PulsoIcons.globe);
  static const libraryAddRounded = AppIconSpec(Icons.library_add_rounded);
  static const libraryBooks =
      AppIconSpec(Icons.library_books, pulso: PulsoIcons.library);
  static const linkRounded =
      AppIconSpec(Icons.link_rounded, pulso: PulsoIcons.link);
  static const lock = AppIconSpec(Icons.lock, pulso: PulsoIcons.lock);
  static const memory = AppIconSpec(Icons.memory, pulso: PulsoIcons.cpu);
  static const memoryRounded =
      AppIconSpec(Icons.memory_rounded, pulso: PulsoIcons.cpu);
  static const mic = AppIconSpec(Icons.mic, pulso: PulsoIcons.mic);
  static const modelTraining = AppIconSpec(Icons.model_training);
  static const moreVertRounded =
      AppIconSpec(Icons.more_vert_rounded, pulso: PulsoIcons.ellipsis);
  static const offlineBoltOutlined = AppIconSpec(Icons.offline_bolt_outlined);
  static const offlineBoltRounded = AppIconSpec(Icons.offline_bolt_rounded);
  static const openInNew = AppIconSpec(Icons.open_in_new);
  static const paletteOutlined =
      AppIconSpec(Icons.palette_outlined, pulso: PulsoIcons.palette);
  static const person = AppIconSpec(Icons.person, pulso: PulsoIcons.user);
  static const personOutline =
      AppIconSpec(Icons.person_outline, pulso: PulsoIcons.user);
  static const photoLibrary =
      AppIconSpec(Icons.photo_library, pulso: PulsoIcons.image);
  static const photoLibraryOutlined =
      AppIconSpec(Icons.photo_library_outlined, pulso: PulsoIcons.image);
  static const photoLibraryRounded =
      AppIconSpec(Icons.photo_library_rounded, pulso: PulsoIcons.image);
  static const playArrowRounded =
      AppIconSpec(Icons.play_arrow_rounded, pulso: PulsoIcons.play);
  static const powerRounded = AppIconSpec(Icons.power_rounded);
  static const powerSettingsNewRounded =
      AppIconSpec(Icons.power_settings_new_rounded);
  static const privacyTipOutlined = AppIconSpec(Icons.privacy_tip_outlined);
  static const psychologyOutlined =
      AppIconSpec(Icons.psychology_outlined, pulso: PulsoIcons.brain);
  static const questionAnswerRounded =
      AppIconSpec(Icons.question_answer_rounded);
  static const recordVoiceOver = AppIconSpec(Icons.record_voice_over);
  static const refresh =
      AppIconSpec(Icons.refresh, pulso: PulsoIcons.refreshCw);
  static const refreshRounded =
      AppIconSpec(Icons.refresh_rounded, pulso: PulsoIcons.refreshCw);
  static const remove = AppIconSpec(Icons.remove);
  static const rocketLaunch = AppIconSpec(Icons.rocket_launch);
  static const rocketLaunchOutlined = AppIconSpec(Icons.rocket_launch_outlined);
  static const save = AppIconSpec(Icons.save);
  static const saveOutlined = AppIconSpec(Icons.save_outlined);
  static const scheduleRounded =
      AppIconSpec(Icons.schedule_rounded, pulso: PulsoIcons.clock);
  static const scienceOutlined = AppIconSpec(Icons.science_outlined);
  static const sdStorageRounded =
      AppIconSpec(Icons.sd_storage_rounded, pulso: PulsoIcons.hardDrive);
  static const search = AppIconSpec(Icons.search, pulso: PulsoIcons.search);
  static const searchRounded =
      AppIconSpec(Icons.search_rounded, pulso: PulsoIcons.search);
  static const settingsOutlined =
      AppIconSpec(Icons.settings_outlined, pulso: PulsoIcons.settings);
  static const shieldOutlined =
      AppIconSpec(Icons.shield_outlined, pulso: PulsoIcons.shieldCheck);
  static const shieldRounded =
      AppIconSpec(Icons.shield_rounded, pulso: PulsoIcons.shieldCheck);
  static const smartToyOutlined =
      AppIconSpec(Icons.smart_toy_outlined, pulso: PulsoIcons.bot);
  static const starBorder = AppIconSpec(Icons.star_border);
  static const starOutline =
      AppIconSpec(Icons.star_outline, pulso: PulsoIcons.star);
  static const starRounded =
      AppIconSpec(Icons.star_rounded, pulso: PulsoIcons.star);
  static const stickyNote2Outlined = AppIconSpec(Icons.sticky_note_2_outlined);
  static const stop = AppIconSpec(Icons.stop, pulso: PulsoIcons.square);
  static const storefront = AppIconSpec(Icons.storefront);
  static const subtitles = AppIconSpec(Icons.subtitles);
  static const summarizeRounded = AppIconSpec(Icons.summarize_rounded);
  static const swapHoriz = AppIconSpec(Icons.swap_horiz);
  static const systemUpdate = AppIconSpec(Icons.system_update);
  static const systemUpdateRounded = AppIconSpec(Icons.system_update_rounded);
  static const tableChartOutlined =
      AppIconSpec(Icons.table_chart_outlined, pulso: PulsoIcons.list);
  static const terminalRounded =
      AppIconSpec(Icons.terminal_rounded, pulso: PulsoIcons.terminal);
  static const thermostatOutlined =
      AppIconSpec(Icons.thermostat_outlined, pulso: PulsoIcons.thermometer);
  static const tipsAndUpdatesOutlined =
      AppIconSpec(Icons.tips_and_updates_outlined);
  static const title = AppIconSpec(Icons.title);
  static const travelExplore = AppIconSpec(Icons.travel_explore);
  static const tune =
      AppIconSpec(Icons.tune, pulso: PulsoIcons.slidersHorizontal);
  static const tuneRounded =
      AppIconSpec(Icons.tune_rounded, pulso: PulsoIcons.slidersHorizontal);
  static const unarchive = AppIconSpec(Icons.unarchive);
  static const update = AppIconSpec(Icons.update);
  static const upload = AppIconSpec(Icons.upload, pulso: PulsoIcons.upload);
  static const uploadFile = AppIconSpec(Icons.upload_file);
  static const verifiedOutlined = AppIconSpec(Icons.verified_outlined);
  static const visibility =
      AppIconSpec(Icons.visibility, pulso: PulsoIcons.eye);
  static const vpnKeyOutlined = AppIconSpec(Icons.vpn_key_outlined);
  static const warningAmber =
      AppIconSpec(Icons.warning_amber, pulso: PulsoIcons.triangleAlert);
  static const warningAmberRounded =
      AppIconSpec(Icons.warning_amber_rounded, pulso: PulsoIcons.triangleAlert);
  static const wifiOffRounded =
      AppIconSpec(Icons.wifi_off_rounded, pulso: PulsoIcons.wifiOff);

  // Hand-named icons used by the chat composer, menus, voice screen and
  // notices. Same rule: edit here to change them everywhere.
  static const send = AppIconSpec(Icons.send_rounded, pulso: PulsoIcons.send);
  static const micOff =
      AppIconSpec(Icons.mic_off_rounded, pulso: PulsoIcons.micOff);
  static const attach =
      AppIconSpec(Icons.attach_file_rounded, pulso: PulsoIcons.paperclip);
  static const photo =
      AppIconSpec(Icons.image_outlined, pulso: PulsoIcons.image);
  static const globe =
      AppIconSpec(Icons.language_rounded, pulso: PulsoIcons.globe);
  static const sparkles =
      AppIconSpec(Icons.auto_awesome_rounded, pulso: PulsoIcons.sparkles);
  static const enhance =
      AppIconSpec(Icons.auto_fix_high_rounded, pulso: PulsoIcons.wandSparkles);
  static const quickPrompts =
      AppIconSpec(Icons.bolt_rounded, pulso: PulsoIcons.zap);
  static const arrowUp =
      AppIconSpec(Icons.arrow_upward_rounded, pulso: PulsoIcons.arrowUp);
  static const phone =
      AppIconSpec(Icons.smartphone_rounded, pulso: PulsoIcons.smartphone);
  static const chip = AppIconSpec(Icons.memory_rounded, pulso: PulsoIcons.cpu);
  static const thermometer =
      AppIconSpec(Icons.thermostat_rounded, pulso: PulsoIcons.thermometer);
  static const volume =
      AppIconSpec(Icons.volume_up_rounded, pulso: PulsoIcons.volume2);
  static const tuneSettings =
      AppIconSpec(Icons.tune_rounded, pulso: PulsoIcons.slidersHorizontal);
  static const gear =
      AppIconSpec(Icons.settings_rounded, pulso: PulsoIcons.settings);
  static const storage =
      AppIconSpec(Icons.storage_rounded, pulso: PulsoIcons.database);
  static const phoneAndroid =
      AppIconSpec(Icons.phone_android_rounded, pulso: PulsoIcons.smartphone);

  static const timer =
      AppIconSpec(Icons.timer_rounded, pulso: PulsoIcons.clock);
  static const alarm = AppIconSpec(Icons.alarm_rounded, pulso: PulsoIcons.bell);
  static const tools =
      AppIconSpec(Icons.build_rounded, pulso: PulsoIcons.wrench);

  /// Every icon by name, for the design-system gallery.
  static const catalog = <(String, AppIconSpec)>[
    ('accessTimeFilledRounded', accessTimeFilledRounded),
    ('add', add),
    ('addCircleOutlineRounded', addCircleOutlineRounded),
    ('addCommentOutlined', addCommentOutlined),
    ('addRounded', addRounded),
    ('apiRounded', apiRounded),
    ('archive', archive),
    ('archiveOutlined', archiveOutlined),
    ('arrowBack', arrowBack),
    ('arrowBackRounded', arrowBackRounded),
    ('arrowDropDown', arrowDropDown),
    ('arrowForwardRounded', arrowForwardRounded),
    ('assignmentOutlined', assignmentOutlined),
    ('attachFileRounded', attachFileRounded),
    ('audioFile', audioFile),
    ('autoAwesome', autoAwesome),
    ('autoAwesomeRounded', autoAwesomeRounded),
    ('barChartOutlined', barChartOutlined),
    ('bolt', bolt),
    ('boltRounded', boltRounded),
    ('bookOutlined', bookOutlined),
    ('brokenImage', brokenImage),
    ('bugReportOutlined', bugReportOutlined),
    ('cameraAlt', cameraAlt),
    ('cameraAltRounded', cameraAltRounded),
    ('cancelRounded', cancelRounded),
    ('check', check),
    ('checkCircle', checkCircle),
    ('checkCircleOutlineRounded', checkCircleOutlineRounded),
    ('checkCircleRounded', checkCircleRounded),
    ('checkRounded', checkRounded),
    ('checklist', checklist),
    ('chevronRight', chevronRight),
    ('chevronRightRounded', chevronRightRounded),
    ('clear', clear),
    ('close', close),
    ('closeRounded', closeRounded),
    ('cloudDownloadOutlined', cloudDownloadOutlined),
    ('cloudOffRounded', cloudOffRounded),
    ('cloudOutlined', cloudOutlined),
    ('code', code),
    ('colorizeOutlined', colorizeOutlined),
    ('compareArrowsRounded', compareArrowsRounded),
    ('copyRounded', copyRounded),
    ('delete', delete),
    ('deleteForeverRounded', deleteForeverRounded),
    ('deleteOutline', deleteOutline),
    ('deleteOutlineRounded', deleteOutlineRounded),
    ('deleteSweepOutlined', deleteSweepOutlined),
    ('deleteSweepRounded', deleteSweepRounded),
    ('description', description),
    ('descriptionOutlined', descriptionOutlined),
    ('dnsRounded', dnsRounded),
    ('download', download),
    ('downloadForOffline', downloadForOffline),
    ('downloadOutlined', downloadOutlined),
    ('downloadRounded', downloadRounded),
    ('edit', edit),
    ('editNote', editNote),
    ('editOutlined', editOutlined),
    ('editRounded', editRounded),
    ('emojiEventsRounded', emojiEventsRounded),
    ('errorOutline', errorOutline),
    ('errorOutlineRounded', errorOutlineRounded),
    ('expandMoreRounded', expandMoreRounded),
    ('exploreRounded', exploreRounded),
    ('extensionRounded', extensionRounded),
    ('faceRetouchingNatural', faceRetouchingNatural),
    ('favorite', favorite),
    ('fileOpenRounded', fileOpenRounded),
    ('filterList', filterList),
    ('folderOpen', folderOpen),
    ('folderOpenRounded', folderOpenRounded),
    ('fontDownloadOffRounded', fontDownloadOffRounded),
    ('forumOutlined', forumOutlined),
    ('gavelOutlined', gavelOutlined),
    ('graphicEqRounded', graphicEqRounded),
    ('helpOutline', helpOutline),
    ('helpOutlineRounded', helpOutlineRounded),
    ('history', history),
    ('historyRounded', historyRounded),
    ('historyToggleOff', historyToggleOff),
    ('hubOutlined', hubOutlined),
    ('image', image),
    ('imageOutlined', imageOutlined),
    ('infoOutline', infoOutline),
    ('infoOutlineRounded', infoOutlineRounded),
    ('iosShareRounded', iosShareRounded),
    ('keyRounded', keyRounded),
    ('keyboardArrowDownRounded', keyboardArrowDownRounded),
    ('label', label),
    ('labelOutline', labelOutline),
    ('languageRounded', languageRounded),
    ('libraryAddRounded', libraryAddRounded),
    ('libraryBooks', libraryBooks),
    ('linkRounded', linkRounded),
    ('lock', lock),
    ('memory', memory),
    ('memoryRounded', memoryRounded),
    ('mic', mic),
    ('modelTraining', modelTraining),
    ('moreVertRounded', moreVertRounded),
    ('offlineBoltOutlined', offlineBoltOutlined),
    ('offlineBoltRounded', offlineBoltRounded),
    ('openInNew', openInNew),
    ('paletteOutlined', paletteOutlined),
    ('person', person),
    ('personOutline', personOutline),
    ('photoLibrary', photoLibrary),
    ('photoLibraryOutlined', photoLibraryOutlined),
    ('photoLibraryRounded', photoLibraryRounded),
    ('playArrowRounded', playArrowRounded),
    ('powerRounded', powerRounded),
    ('powerSettingsNewRounded', powerSettingsNewRounded),
    ('privacyTipOutlined', privacyTipOutlined),
    ('psychologyOutlined', psychologyOutlined),
    ('questionAnswerRounded', questionAnswerRounded),
    ('recordVoiceOver', recordVoiceOver),
    ('refresh', refresh),
    ('refreshRounded', refreshRounded),
    ('remove', remove),
    ('rocketLaunch', rocketLaunch),
    ('rocketLaunchOutlined', rocketLaunchOutlined),
    ('save', save),
    ('saveOutlined', saveOutlined),
    ('scheduleRounded', scheduleRounded),
    ('scienceOutlined', scienceOutlined),
    ('sdStorageRounded', sdStorageRounded),
    ('search', search),
    ('searchRounded', searchRounded),
    ('settingsOutlined', settingsOutlined),
    ('shieldOutlined', shieldOutlined),
    ('shieldRounded', shieldRounded),
    ('smartToyOutlined', smartToyOutlined),
    ('starBorder', starBorder),
    ('starOutline', starOutline),
    ('starRounded', starRounded),
    ('stickyNote2Outlined', stickyNote2Outlined),
    ('stop', stop),
    ('storefront', storefront),
    ('subtitles', subtitles),
    ('summarizeRounded', summarizeRounded),
    ('swapHoriz', swapHoriz),
    ('systemUpdate', systemUpdate),
    ('systemUpdateRounded', systemUpdateRounded),
    ('tableChartOutlined', tableChartOutlined),
    ('terminalRounded', terminalRounded),
    ('thermostatOutlined', thermostatOutlined),
    ('tipsAndUpdatesOutlined', tipsAndUpdatesOutlined),
    ('title', title),
    ('travelExplore', travelExplore),
    ('tune', tune),
    ('tuneRounded', tuneRounded),
    ('unarchive', unarchive),
    ('update', update),
    ('upload', upload),
    ('uploadFile', uploadFile),
    ('verifiedOutlined', verifiedOutlined),
    ('visibility', visibility),
    ('vpnKeyOutlined', vpnKeyOutlined),
    ('warningAmber', warningAmber),
    ('warningAmberRounded', warningAmberRounded),
    ('wifiOffRounded', wifiOffRounded),
    ('send', send),
    ('micOff', micOff),
    ('attach', attach),
    ('photo', photo),
    ('globe', globe),
    ('sparkles', sparkles),
    ('enhance', enhance),
    ('quickPrompts', quickPrompts),
    ('arrowUp', arrowUp),
    ('phone', phone),
    ('chip', chip),
    ('thermometer', thermometer),
    ('volume', volume),
    ('tuneSettings', tuneSettings),
    ('gear', gear),
    ('storage', storage),
    ('phoneAndroid', phoneAndroid),
    ('timer', timer),
    ('alarm', alarm),
    ('tools', tools),
  ];
}
