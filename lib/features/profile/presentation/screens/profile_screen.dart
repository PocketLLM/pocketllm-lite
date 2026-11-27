import 'dart:convert';
import 'package:pocketllm_lite/design_system/components/glass.dart';

import 'package:avatar_maker/avatar_maker.dart' hide AppLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/profile_provider.dart';

/// Profile customization screen with `avatar_maker`, backdrop palette picker,
/// photo upload fallback, dirty-state tracking (Save is disabled until a
/// change is made), and instant `profileProvider` SVG sync so Settings updates
/// on the exact frame you return.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final PersistentAvatarMakerController _avatarController;

  late String _savedName;
  late String _savedBio;
  late int _savedColorValue;
  String? _savedImageBase64;
  String _savedAvatarSvg = '';
  bool _avatarCustomized = false;

  late Color _avatarColor;
  String? _avatarImageBase64;
  final ImagePicker _picker = ImagePicker();

  static const List<MapEntry<String, Color>> _colorOptions = [
    MapEntry('Iris', Color(0xFF6750A4)),
    MapEntry('Cobalt', Color(0xFF2842FF)),
    MapEntry('Indigo', Color(0xFF4F46E5)),
    MapEntry('Teal', Color(0xFF0D9488)),
    MapEntry('Emerald', Color(0xFF10B981)),
    MapEntry('Amber', Color(0xFFF59E0B)),
    MapEntry('Rose', Color(0xFFF43F5E)),
    MapEntry('Slate', Color(0xFF475569)),
  ];

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _savedName = profile.name.trim();
    _savedBio = profile.bio.trim();
    _savedColorValue = profile.avatarColor;
    _savedImageBase64 = profile.avatarImageBase64;
    _savedAvatarSvg = profile.avatarSvg ?? '';

    _nameController = TextEditingController(text: profile.name)
      ..addListener(_onFieldEdited);
    _bioController = TextEditingController(text: profile.bio)
      ..addListener(_onFieldEdited);
    _avatarColor = Color(profile.avatarColor);
    _avatarImageBase64 = profile.avatarImageBase64;

    _avatarController =
        (profile.avatarSvg != null && profile.avatarSvg!.isNotEmpty)
            ? PersistentAvatarMakerController.fromSvg(svg: profile.avatarSvg!)
            : PersistentAvatarMakerController();
    _avatarController.addListener(_onAvatarControllerChanged);
  }

  void _onFieldEdited() {
    if (mounted) setState(() {});
  }

  void _onAvatarControllerChanged() {
    if (!mounted) return;
    if (_savedAvatarSvg.isEmpty &&
        _avatarController.displayedAvatarSVG.isNotEmpty &&
        !_avatarCustomized) {
      // Capture initial hydrated SVG baseline without marking dirty.
      _savedAvatarSvg = _avatarController.displayedAvatarSVG;
    }
    setState(() {});
  }

  bool get _hasChanges {
    if (_nameController.text.trim() != _savedName) return true;
    if (_bioController.text.trim() != _savedBio) return true;
    if (_avatarColor.toARGB32() != _savedColorValue) return true;
    if (_avatarImageBase64 != _savedImageBase64) return true;
    if (_avatarCustomized &&
        _avatarController.displayedAvatarSVG != _savedAvatarSvg) {
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_onFieldEdited)
      ..dispose();
    _bioController
      ..removeListener(_onFieldEdited)
      ..dispose();
    _avatarController
      ..removeListener(_onAvatarControllerChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    HapticFeedback.selectionClick();
    final action = await showGlassSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            if (_avatarImageBase64 != null)
              ListTile(
                leading: Icon(
                  LucideIcons.sparkles,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Use custom avatar instead'),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (action == null) return;
    if (action == 'remove') {
      setState(() => _avatarImageBase64 = null);
      return;
    }

    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _avatarImageBase64 = base64Encode(bytes));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  void _showColorPicker() {
    HapticFeedback.selectionClick();
    final theme = Theme.of(context);
    showGlassSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Backdrop color', style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: _colorOptions.map((option) {
                  final isSelected =
                      _avatarColor.toARGB32() == option.value.toARGB32();
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _avatarColor = option.value);
                      Navigator.pop(context);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: option.value,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
                                    width: 3,
                                  )
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  LucideIcons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(option.key, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_hasChanges) return;
    await _avatarController.saveAvatarSVG();
    final currentSvg = _avatarController.displayedAvatarSVG;
    final trimmedName = _nameController.text.trim();
    final trimmedBio = _bioController.text.trim();
    final colorValue = _avatarColor.toARGB32();

    await ref.read(profileProvider.notifier).updateProfile(
          name: trimmedName,
          bio: trimmedBio,
          avatarColor: colorValue,
          avatarImageBase64: _avatarImageBase64,
          avatarSvg: currentSvg,
        );
    if (_avatarImageBase64 == null) {
      await ref.read(profileProvider.notifier).removeAvatarImage();
    }

    if (!mounted) return;
    setState(() {
      _savedName = trimmedName;
      _savedBio = trimmedBio;
      _savedColorValue = colorValue;
      _savedImageBase64 = _avatarImageBase64;
      _savedAvatarSvg = currentSvg;
      _avatarCustomized = false;
    });
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile saved'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canSave = _hasChanges;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ──
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
              child: Row(
                children: [
                  _HeaderCircleButton(
                    icon: LucideIcons.arrowLeft,
                    tooltip: 'Back',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customize Profile',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          canSave ? 'Unsaved changes' : 'Up to date',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: canSave
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _HeaderCircleButton(
                    icon: LucideIcons.shuffle,
                    tooltip: 'Randomize avatar',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _avatarImageBase64 = null;
                        _avatarCustomized = true;
                      });
                      _avatarController.randomizedSelectedOptions();
                    },
                  ),
                  const SizedBox(width: 8),
                  _HeaderCircleButton(
                    icon: LucideIcons.camera,
                    tooltip: 'Upload photo',
                    onPressed: _pickImage,
                  ),
                  const SizedBox(width: 8),
                  // Save button — strictly disabled unless profile has changes
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: canSave
                          ? colors.onSurface
                          : colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: canSave ? _saveProfile : null,
                        child: Tooltip(
                          message:
                              canSave ? 'Save profile' : 'No changes to save',
                          child: Icon(
                            LucideIcons.check,
                            size: 19,
                            color: canSave
                                ? colors.surface
                                : colors.onSurfaceVariant.withValues(
                                    alpha: 0.35,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Scrollable Preview + Name/Bio + AvatarMakerCustomizer ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  Container(
                    height: 224,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: _avatarImageBase64 != null
                              ? CircleAvatar(
                                  radius: 82,
                                  backgroundColor: _avatarColor,
                                  backgroundImage: MemoryImage(
                                    base64Decode(_avatarImageBase64!),
                                  ),
                                )
                              : AvatarMakerAvatar(
                                  controller: _avatarController,
                                  radius: 82,
                                  backgroundColor:
                                      _avatarColor.withValues(alpha: 0.22),
                                ),
                        ),
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: _HeaderCircleButton(
                            icon: LucideIcons.palette,
                            tooltip: 'Change backdrop color',
                            onPressed: _showColorPicker,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Display name',
                      prefixIcon: const Icon(LucideIcons.user, size: 19),
                      filled: true,
                      fillColor: colors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bioController,
                    maxLines: 2,
                    minLines: 1,
                    decoration: InputDecoration(
                      hintText: 'Bio or status (optional)',
                      prefixIcon: const Icon(LucideIcons.sparkles, size: 19),
                      filled: true,
                      fillColor: colors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AvatarMakerCustomizer(
                    controller: _avatarController,
                    autosave: false,
                    scaffoldHeight: 360,
                    onChange: (_) {
                      setState(() {
                        _avatarCustomized = true;
                        _avatarImageBase64 = null;
                      });
                    },
                    theme: AvatarMakerThemeData(
                      primaryBgColor: colors.surface,
                      secondaryBgColor: colors.surface,
                      iconColor: colors.onSurface,
                      selectedIconColor: colors.onSurface,
                      unselectedIconColor: colors.onSurfaceVariant,
                      labelTextStyle: theme.textTheme.labelMedium!.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      nbrTilesRow: 3,
                      tilePadding: const EdgeInsets.all(8),
                      tileMargin: const EdgeInsets.all(6),
                      selectedTileDecoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: colors.onSurface,
                          width: 2.0,
                        ),
                      ),
                      unselectedTileDecoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      boxDecoration: const BoxDecoration(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 42,
      height: 42,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 19, color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}
