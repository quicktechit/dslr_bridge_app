import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/album_record.dart';
import '../../providers/ptp_ip_import_provider.dart';
import '../widgets/camera_grid_picker.dart';
import 'review_screen.dart';

/// Option 2: Wi-Fi + PTP/IP (wireless pull).
class WifiImportScreen extends StatefulWidget {
  const WifiImportScreen({
    super.key,
    this.album,
    this.slug,
  });

  final AlbumRecord? album;
  final String? slug;

  @override
  State<WifiImportScreen> createState() => _WifiImportScreenState();
}

class _WifiImportScreenState extends State<WifiImportScreen> {
  late final PtpIpImportProvider _provider;
  final TextEditingController _manualIp = TextEditingController();

  @override
  void initState() {
    super.initState();
    _provider = context.read<PtpIpImportProvider>();

    final targetSlug = widget.slug ?? widget.album?.slug ?? widget.album?.code ?? widget.album?.name;
    if (targetSlug != null && targetSlug.trim().isNotEmpty) {
      _provider.setSelectedSlug(targetSlug.trim(), notify: false);
    }
    if (widget.album != null) {
      _provider.setSelectedAlbumRecord(widget.album!, notify: false);
    }
  }

  @override
  void dispose() {
    _manualIp.dispose();
    // Retains active session when switching tabs or screens.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PtpIpImportProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.wifi_rounded, color: AppTheme.wifiColor),
            SizedBox(width: 10),
            Text('Wi-Fi PTP/IP Import'),
          ],
        ),
        actions: [
          if (provider.isConnected)
            IconButton(
              tooltip: 'Disconnect Camera',
              icon: const Icon(Icons.power_settings_new_rounded, color: Colors.redAccent),
              onPressed: () => provider.disconnect(),
            ),
        ],
      ),
      body: provider.isConnected || (provider.busy && provider.files.isNotEmpty)
          ? CameraGridPicker(provider: provider)
          : _buildConnect(context, provider),
    );
  }

  Widget _buildConnect(BuildContext context, PtpIpImportProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (provider.busy) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(strokeWidth: 4),
            ),
            const SizedBox(height: 20),
            Text(
              provider.status ?? 'Connecting to camera via Wi-Fi...',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (provider.lastSummary != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: scheme.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    provider.lastSummary!,
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ReviewScreen()),
                  ),
                  child: const Text('Review Grid'),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: scheme.surfaceContainer,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.wifiColor.withValues(alpha: 0.8),
                      AppTheme.wifiColor.withValues(alpha: 0.4),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.wifiColor.withValues(alpha: 0.3),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(Icons.wifi_rounded, size: 42, color: Colors.white),
              ),
              const SizedBox(height: 18),
              Text(
                'Join the Camera\'s Wi-Fi Network',
                textAlign: TextAlign.center,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'Enable Wi-Fi on your Canon/Nikon/Sony/Fujifilm camera and connect your phone to the camera hotspot (or connect both to the same Wi-Fi).',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: provider.discover,
            icon: const Icon(Icons.search_rounded),
            label: const Text(
              'Discover Camera Automatically',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (provider.hasDiscovered && provider.foundHosts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'No camera responded to auto-discovery. Verify Wi-Fi or enter IP below.',
              style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
        for (final host in provider.foundHosts)
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.wifiColor),
              title: Text(host, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Discovered PTP/IP Camera'),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onTap: () => provider.connectTo(host),
            ),
          ),
        const SizedBox(height: 28),
        Text('Manual Connection by IP', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _manualIp,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Camera IP Address',
                  hintText: '192.168.1.1',
                  prefixIcon: Icon(Icons.lan_rounded),
                ),
                onSubmitted: provider.connectTo,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: () => provider.connectTo(_manualIp.text),
                child: const Text('Connect', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        if (provider.error != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              provider.error!,
              style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}
