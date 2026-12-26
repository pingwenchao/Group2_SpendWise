import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Descriptor for a curated gradient preset avatar.
class AvatarPreset {
  final String id;
  final IconData icon;
  final List<Color> colors;

  const AvatarPreset({
    required this.id,
    required this.icon,
    required this.colors,
  });

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      );
}

/// Curated set of 8 vibrant preset avatars so users can personalize their
/// profile even without uploading a real photo.
class AvatarPresetCatalog {
  AvatarPresetCatalog._();

  static const List<AvatarPreset> presets = [
    AvatarPreset(
      id: 'mint',
      icon: Icons.eco_rounded,
      colors: [Color(0xFF00A86B), Color(0xFF2DD4A3)],
    ),
    AvatarPreset(
      id: 'sky',
      icon: Icons.rocket_launch_rounded,
      colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
    ),
    AvatarPreset(
      id: 'amber',
      icon: Icons.wb_sunny_rounded,
      colors: [Color(0xFFF59E0B), Color(0xFFFCD34D)],
    ),
    AvatarPreset(
      id: 'violet',
      icon: Icons.auto_awesome_rounded,
      colors: [Color(0xFF7C3AED), Color(0xFFA78BFA)],
    ),
    AvatarPreset(
      id: 'coral',
      icon: Icons.favorite_rounded,
      colors: [Color(0xFFEF4444), Color(0xFFFB7185)],
    ),
    AvatarPreset(
      id: 'teal',
      icon: Icons.school_rounded,
      colors: [Color(0xFF0D9488), Color(0xFF2DD4BF)],
    ),
    AvatarPreset(
      id: 'indigo',
      icon: Icons.headphones_rounded,
      colors: [Color(0xFF4F46E5), Color(0xFF818CF8)],
    ),
    AvatarPreset(
      id: 'rose',
      icon: Icons.pets_rounded,
      colors: [Color(0xFFEC4899), Color(0xFFF472B6)],
    ),
  ];

  static AvatarPreset? byId(String? id) {
    final cleaned = id?.trim().toLowerCase();
    if (cleaned == null || cleaned.isEmpty) return null;
    for (final preset in presets) {
      if (preset.id == cleaned) return preset;
    }
    return null;
  }
}

/// Unified user avatar rendering priority:
/// 1. Custom decoded photo (`avatarBase64`)
/// 2. Curated preset gradient icon (`avatarPreset`)
/// 3. Mint-emerald gradient initials derived from `name`
class UserAvatar extends StatelessWidget {
  final String name;
  final String? avatarPreset;
  final String? avatarBase64;
  final double size;
  final bool showBorder;

  const UserAvatar({
    super.key,
    required this.name,
    this.avatarPreset,
    this.avatarBase64,
    this.size = 48,
    this.showBorder = false,
  });

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    return words.take(2).map((w) => w.characters.first).join().toUpperCase();
  }

  Uint8List? _decodePhoto() {
    final raw = avatarBase64?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      final bytes = base64Decode(raw);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoBytes = _decodePhoto();
    final preset = AvatarPresetCatalog.byId(avatarPreset);
    final borderSide = showBorder
        ? Border.all(
            color: Colors.white,
            width: size >= 72 ? 3 : 2,
          )
        : null;

    Widget content;
    if (photoBytes != null) {
      content = ClipOval(
        child: Image.memory(
          photoBytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(preset),
        ),
      );
    } else {
      content = _fallback(preset);
    }

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: borderSide,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00A86B).withValues(alpha: 0.22),
              blurRadius: size >= 72 ? 18 : 10,
              offset: Offset(0, size >= 72 ? 6 : 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }

  Widget _fallback(AvatarPreset? preset) {
    if (preset != null) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: preset.gradient),
        child: Center(
          child: Icon(
            preset.icon,
            color: Colors.white,
            size: size * 0.48,
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF00A86B), Color(0xFF2DD4A3)],
        ),
      ),
      child: Center(
        child: Text(
          _initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}
