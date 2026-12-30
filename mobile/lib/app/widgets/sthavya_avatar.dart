import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';

const List<String> sthavyaAvatarKeys = [
  'avatar_01',
  'avatar_02',
  'avatar_03',
  'avatar_04',
  'avatar_05',
  'avatar_06',
  'avatar_07',
  'avatar_08',
  'avatar_09',
  'avatar_10',
];

String resolveSthavyaAvatarKey(String? avatarKey, {String? seed}) {
  if (avatarKey != null && sthavyaAvatarKeys.contains(avatarKey)) {
    return avatarKey;
  }
  final source = (seed ?? '').trim();
  if (source.isEmpty) {
    return sthavyaAvatarKeys.first;
  }
  var hash = 0;
  for (final codeUnit in source.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7fffffff;
  }
  return sthavyaAvatarKeys[hash % sthavyaAvatarKeys.length];
}

class SthavyaAvatar extends StatelessWidget {
  const SthavyaAvatar({
    this.avatarKey,
    this.seed,
    this.radius = 24,
    this.showBorder = true,
    super.key,
  });

  final String? avatarKey;
  final String? seed;
  final double radius;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final key = resolveSthavyaAvatarKey(avatarKey, seed: seed);
    final size = radius * 2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.sunken,
        shape: BoxShape.circle,
        border: showBorder ? Border.all(color: t.line, width: 1.5) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/avatars/$key.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.person,
          size: radius * 1.1,
          color: t.inkMuted,
        ),
      ),
    );
  }
}
