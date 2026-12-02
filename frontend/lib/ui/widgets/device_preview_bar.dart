import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sandbox/constants/sandbox_colors.dart';
import 'package:sandbox/constants/sandbox_paddings.dart';
import 'package:sandbox/constants/sandbox_text_style.dart';
import 'package:sandbox/data-layer/providers/messages_provider.dart';

/// "Preview as: Desktop | Tablet | Mobile" strip shown above a rendered email.
class DevicePreviewBar extends StatelessWidget {
  const DevicePreviewBar({super.key});

  static IconData _iconFor(PreviewDevice device) {
    switch (device) {
      case PreviewDevice.desktop:
        return Icons.desktop_windows_outlined;
      case PreviewDevice.tablet:
        return Icons.tablet_mac_outlined;
      case PreviewDevice.mobile:
        return Icons.smartphone_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final PreviewDevice selected = context.watch<MessagesProvider>().previewDevice;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: SandboxPaddings.m,
        vertical: SandboxPaddings.xs,
      ),
      decoration: BoxDecoration(
        color: SandboxColors.white,
        border: Border(
          bottom: BorderSide(width: 1, color: SandboxColors.grey2),
        ),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: SandboxPaddings.xs,
        runSpacing: SandboxPaddings.xs,
        children: [
          Text(
            'Preview as',
            style: SandboxTextStyle.bodySmall.copyWith(color: SandboxColors.grey3),
          ),
          const SizedBox(width: SandboxPaddings.xs),
          for (final PreviewDevice device in PreviewDevice.values)
            _DeviceChip(
              device: device,
              icon: _iconFor(device),
              selected: device == selected,
              onTap: () => context.read<MessagesProvider>().setPreviewDevice(device),
            ),
          if (selected.width != null)
            Padding(
              padding: const EdgeInsets.only(left: SandboxPaddings.xs),
              child: Text(
                '${selected.width!.round()} px',
                style: SandboxTextStyle.bodySmall.copyWith(color: SandboxColors.grey3),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceChip extends StatelessWidget {
  final PreviewDevice device;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DeviceChip({
    required this.device,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? SandboxColors.blue : SandboxColors.grey3;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Preview as ${device.label}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SandboxPaddings.s,
            vertical: SandboxPaddings.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: selected ? SandboxColors.blue.withOpacity(0.08) : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: SandboxPaddings.xs),
              Text(
                device.label,
                style: SandboxTextStyle.bodySmall.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
