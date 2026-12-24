import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/ftp_receive_provider.dart';
import 'review_screen.dart';

/// Option 4: in-app FTP server (wireless push).
class FtpReceiveScreen extends StatelessWidget {
  const FtpReceiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ftp = context.watch<FtpReceiveProvider>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.podcasts_rounded, color: AppTheme.ftpColor),
            SizedBox(width: 10),
            Text('FTP Live Tether'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: ftp.isRunning
                    ? [
                        AppTheme.ftpColor.withValues(alpha: 0.25),
                        scheme.surfaceContainerHigh,
                      ]
                    : [
                        scheme.surfaceContainer,
                        scheme.surfaceContainerLow,
                      ],
              ),
              border: Border.all(
                color: ftp.isRunning
                    ? AppTheme.ftpColor.withValues(alpha: 0.5)
                    : scheme.outlineVariant,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.brandGold.withValues(alpha: isDark ? 0.08 : 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: ftp.isRunning
                            ? AppTheme.emeraldGreen
                            : scheme.outline,
                        boxShadow: [
                          if (ftp.isRunning)
                            BoxShadow(
                              color: AppTheme.emeraldGreen.withValues(alpha: 0.8),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ftp.isRunning
                            ? 'LIVE TETHERING SERVER ACTIVE'
                            : 'FTP SERVER STOPPED',
                        style: TextStyle(
                          color: ftp.isRunning ? AppTheme.emeraldGreen : scheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  ftp.isRunning
                      ? 'Keep this app active while shooting. Every photo taken on your camera will automatically stream live into your review grid.'
                      : 'Connect your camera and phone to the same Wi-Fi network (or phone hotspot), then start the server.',
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ftp.isRunning
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.error,
                            foregroundColor: scheme.onError,
                          ),
                          onPressed: ftp.stop,
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text(
                            'Stop Tether Server',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        )
                      : FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.ftpColor,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: ftp.isStarting ? null : ftp.start,
                          icon: ftp.isStarting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow_rounded),
                          label: const Text(
                            'Start Tether Server',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                ),
                if (ftp.error != null) ...[
                  const SizedBox(height: 12),
                  Text(ftp.error!, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(Icons.settings_input_component_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                'Camera Setup Credentials',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Enter these parameters in your Canon/Nikon/Sony/Fujifilm camera FTP menu.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                _CredentialRow(
                  label: 'Host IP Address',
                  value: ftp.primaryIp ?? (ftp.isRunning ? 'Not connected to Wi-Fi' : 'Start server to view'),
                  copyable: ftp.primaryIp != null,
                  icon: Icons.lan_rounded,
                ),
                const Divider(height: 1),
                _CredentialRow(
                  label: 'FTP Port',
                  value: '${ftp.port}',
                  copyable: true,
                  icon: Icons.numbers_rounded,
                ),
                const Divider(height: 1),
                _CredentialRow(
                  label: 'Username',
                  value: ftp.user,
                  copyable: true,
                  icon: Icons.person_rounded,
                ),
                const Divider(height: 1),
                _CredentialRow(
                  label: 'Password',
                  value: ftp.password,
                  copyable: true,
                  icon: Icons.key_rounded,
                ),
              ],
            ),
          ),
          if (ftp.addresses.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                'Other IP interfaces: ${ftp.addresses.skip(1).map((a) => a.ip).join(', ')}',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          if (ftp.isRunning) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                _CounterCard(
                  label: 'Received',
                  value: '${ftp.received}',
                  color: AppTheme.emeraldGreen,
                  icon: Icons.move_to_inbox_rounded,
                ),
                const SizedBox(width: 10),
                _CounterCard(
                  label: 'Duplicates',
                  value: '${ftp.duplicates}',
                  color: AppTheme.amberGold,
                  icon: Icons.copy_rounded,
                ),
                const SizedBox(width: 10),
                _CounterCard(
                  label: 'Cameras',
                  value: '${ftp.clients}',
                  color: AppTheme.electricCyan,
                  icon: Icons.camera_alt_rounded,
                ),
              ],
            ),
          ],
          if (ftp.log.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(Icons.terminal_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Text('Live Transfer Feed', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF101B1E) : const Color(0xFFEEF5F7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.deepTeal.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in ftp.log.take(10))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        line,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFF00E676),
                          height: 1.3,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ReviewScreen()),
              ),
              icon: const Icon(Icons.photo_library_rounded),
              label: const Text(
                'Open Review Grid',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CredentialRow extends StatelessWidget {
  const _CredentialRow({
    required this.label,
    required this.value,
    this.copyable = true,
    required this.icon,
  });

  final String label;
  final String value;
  final bool copyable;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: Icon(icon, size: 20, color: scheme.primary),
      title: Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
      subtitle: SelectableText(
        value,
        style: TextStyle(
          color: scheme.onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      trailing: copyable && value.isNotEmpty
          ? IconButton(
              tooltip: 'Copy $label',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copied to clipboard')),
                );
              },
            )
          : null,
    );
  }
}

class _CounterCard extends StatelessWidget {
  const _CounterCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
