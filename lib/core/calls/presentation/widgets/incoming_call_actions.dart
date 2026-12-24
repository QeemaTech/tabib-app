import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/extension/app_extension.dart';

/// Decline (red) and Accept (green) buttons. Standard call colours, which the
/// app theme doesn't define.
class IncomingCallActions extends StatelessWidget {
  const IncomingCallActions({
    super.key,
    required this.onAccept,
    required this.onDecline,
  });

  final VoidCallback onAccept;
  final VoidCallback onDecline;

  static const Color _declineColor = Color(0xFFE53935);
  static const Color _acceptColor = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _RoundAction(
          icon: Icons.call_end,
          label: 'calls.decline'.tr(),
          color: _declineColor,
          onTap: onDecline,
        ),
        _RoundAction(
          icon: Icons.call,
          label: 'calls.accept'.tr(),
          color: _acceptColor,
          onTap: onAccept,
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 72,
              child: Icon(icon, color: theme.whiteColor, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: theme.medium16.copyWith(color: theme.whiteColor)),
      ],
    );
  }
}
