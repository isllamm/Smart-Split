import 'package:material_ui/material_ui.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

/// Circular initials badge colored from [GroupMember.avatarColorHex].
class MemberAvatarBadge extends StatelessWidget {
  /// Creates a [MemberAvatarBadge].
  const new({required this.member, this.radius = 16, super.key});

  /// Member represented by this avatar.
  final GroupMember member;

  /// Circle avatar radius in logical pixels.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bgColor = _parseHexColor(member.avatarColorHex);
    return Semantics(
      label: member.displayName,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: bgColor,
        child: Text(
          member.initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.68,
          ),
        ),
      ),
    );
  }

  static Color _parseHexColor(String hex) {
    final clean = hex.replaceFirst('#', '').trim();
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) {
        return Color(value);
      }
    }
    return const Color(0xFF059669);
  }
}
