import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/photo_record.dart';

/// Small pill badge showing where a photo came from: USB, Wi-Fi or FTP.
class SourceBadge extends StatelessWidget {
  const SourceBadge(this.source, {super.key});

  final PhotoSource source;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (source) {
      PhotoSource.usb => (AppTheme.usbColor, Icons.usb_rounded),
      PhotoSource.ptpip => (AppTheme.wifiColor, Icons.wifi_rounded),
      PhotoSource.ftp => (AppTheme.ftpColor, Icons.podcasts_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            source.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
