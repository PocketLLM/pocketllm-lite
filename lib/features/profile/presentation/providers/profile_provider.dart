import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';

class ProfileState {
  final String name;
  final String bio;
  final int avatarColor;
  final String? avatarImageBase64;
  final String? avatarSvg;

  const ProfileState({
    required this.name,
    required this.bio,
    required this.avatarColor,
    this.avatarImageBase64,
    this.avatarSvg,
  });

  ProfileState copyWith({
    String? name,
    String? bio,
    int? avatarColor,
    String? avatarImageBase64,
    String? avatarSvg,
  }) {
    return ProfileState(
      name: name ?? this.name,
      bio: bio ?? this.bio,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarImageBase64: avatarImageBase64 ?? this.avatarImageBase64,
      avatarSvg: avatarSvg ?? this.avatarSvg,
    );
  }
}

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    final storage = ref.read(storageServiceProvider);
    return ProfileState(
      name: storage.getSetting(AppConstants.profileNameKey, defaultValue: ''),
      bio: storage.getSetting(AppConstants.profileBioKey, defaultValue: ''),
      avatarColor: storage.getSetting(
        AppConstants.profileAvatarColorKey,
        defaultValue: const Color(0xFF6750A4).toARGB32(),
      ),
      avatarImageBase64: storage.getSetting(
        AppConstants.profileAvatarImageKey,
        defaultValue: null,
      ),
      avatarSvg: storage.getSetting(
        AppConstants.profileAvatarSvgKey,
        defaultValue: null,
      ),
    );
  }

  Future<void> updateProfile({
    String? name,
    String? bio,
    int? avatarColor,
    String? avatarImageBase64,
    String? avatarSvg,
  }) async {
    final storage = ref.read(storageServiceProvider);

    if (name != null) {
      await storage.saveSetting(AppConstants.profileNameKey, name);
    }
    if (bio != null) {
      await storage.saveSetting(AppConstants.profileBioKey, bio);
    }
    if (avatarColor != null) {
      await storage.saveSetting(
        AppConstants.profileAvatarColorKey,
        avatarColor,
      );
    }
    if (avatarImageBase64 != null) {
      await storage.saveSetting(
        AppConstants.profileAvatarImageKey,
        avatarImageBase64,
      );
    }
    if (avatarSvg != null && avatarSvg.isNotEmpty) {
      await storage.saveSetting(
        AppConstants.profileAvatarSvgKey,
        avatarSvg,
      );
    }

    state = state.copyWith(
      name: name,
      bio: bio,
      avatarColor: avatarColor,
      avatarImageBase64: avatarImageBase64,
      avatarSvg: (avatarSvg != null && avatarSvg.isNotEmpty)
          ? avatarSvg
          : state.avatarSvg,
    );
  }

  Future<void> removeAvatarImage() async {
    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting(AppConstants.profileAvatarImageKey, null);

    state = ProfileState(
      name: state.name,
      bio: state.bio,
      avatarColor: state.avatarColor,
      avatarImageBase64: null,
      avatarSvg: state.avatarSvg,
    );
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);
