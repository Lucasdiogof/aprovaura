import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/profile/l10n/profile_strings.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';

/// Só uma pessoa por sessão: guardar a última evita decodificar (e piscar) a
/// foto a cada reconstrução.
(String, ImageProvider)? _last;

/// Imagem de `profiles.avatar_url`; null quando não há foto (ou é inválida).
ImageProvider? profilePhoto(String? url) {
  if (url == null || url.isEmpty) return null;
  if (_last case (final key, final image) when key == url) return image;
  final ImageProvider image;
  if (url.startsWith('data:')) {
    try {
      image = MemoryImage(UriData.parse(url).contentAsBytes());
    } on FormatException {
      return null;
    }
  } else {
    image = NetworkImage(url);
  }
  _last = (url, image);
  return image;
}

/// A foto vai no próprio perfil: só a pessoa lê (RLS) e some com a conta.
/// Null quando não é uma imagem aceita ou passou do limite.
/// shortcut: a foto (até ~30 KB) mora na tabela profiles, passar para o
/// Storage se outras pessoas forem ver a foto ou a tabela crescer demais.
@visibleForTesting
String? encodeProfilePhoto(Uint8List bytes) {
  if (bytes.length > 300 * 1024) return null;
  final mime = switch (bytes) {
    [0xFF, 0xD8, 0xFF, ...] => 'image/jpeg',
    [0x89, 0x50, 0x4E, 0x47, ...] => 'image/png',
    [0x52, 0x49, 0x46, 0x46, _, _, _, _, 0x57, 0x45, 0x42, 0x50, ...] =>
      'image/webp',
    _ => null,
  };
  return mime == null ? null : 'data:$mime;base64,${base64Encode(bytes)}';
}

/// Foto do perfil com o anel; tocar escolhe, troca ou remove.
class ProfilePhotoButton extends StatelessWidget {
  const ProfilePhotoButton({required this.url, super.key});

  final String? url;

  Future<void> _onTap(BuildContext context, ProfileStrings t) async {
    if (profilePhoto(url) == null) return _pick(context, t);
    await AppInfoBottomSheet.showInfo(
      context,
      title: t.photoTitle,
      description: t.photoDescription,
      primaryActionLabel: t.photoChange,
      onPrimaryAction: () => _pick(context, t),
      secondaryActionLabel: t.photoRemove,
      onSecondaryAction: () => _save(context, t, ''),
    );
  }

  Future<void> _pick(BuildContext context, ProfileStrings t) async {
    String? photo;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return;
      photo = encodeProfilePhoto(await file.readAsBytes());
    } catch (_) {}
    if (!context.mounted) return;
    if (photo == null) {
      await AppInfoBottomSheet.showError(context, description: t.photoInvalid);
      return;
    }
    await _save(context, t, photo);
  }

  Future<void> _save(
    BuildContext context,
    ProfileStrings t,
    String photo,
  ) async {
    final result = await context.read<ProfileCubit>().updateProfile(
      avatarUrl: photo,
    );
    if (result is Error && context.mounted) {
      await AppInfoBottomSheet.showError(
        context,
        description: t.photoSaveFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ProfileStrings(context.watch<LocaleCubit>().state);
    final colors = context.colors;
    final photo = profilePhoto(url);
    return Semantics(
      container: true,
      button: true,
      label: photo == null ? t.photoAdd : t.photoTitle,
      child: InkWell(
        onTap: () => _onTap(context, t),
        customBorder: const CircleBorder(),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.primary, width: 2),
              ),
              child: CircleAvatar(
                radius: 36,
                backgroundColor: colors.primary.withValues(alpha: 0.14),
                backgroundImage: photo,
                child: photo != null
                    ? null
                    : Icon(
                        Icons.person_outline,
                        color: colors.primary,
                        size: 32,
                      ),
              ),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary,
                  border: Border.all(color: colors.background, width: 2),
                ),
                child: const Icon(
                  Icons.photo_camera_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
