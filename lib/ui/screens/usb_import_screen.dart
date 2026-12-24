import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/album_record.dart';
import '../../providers/camera_browser_provider.dart';
import '../../providers/usb_import_provider.dart';
import '../widgets/camera_grid_picker.dart';
import 'review_screen.dart';

/// Option 1: USB-C / OTG + PTP/MTP.
class UsbImportScreen extends StatefulWidget {
  const UsbImportScreen({
    super.key,
    this.album,
    this.slug,
  });

  final AlbumRecord? album;
  final String? slug;

  @override
  State<UsbImportScreen> createState() => _UsbImportScreenState();
}

class _UsbImportScreenState extends State<UsbImportScreen> {
  late final UsbImportProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<UsbImportProvider>();

    final targetSlug = widget.slug ?? widget.album?.slug ?? widget.album?.code ?? widget.album?.name;
    if (targetSlug != null && targetSlug.trim().isNotEmpty) {
      _provider.setSelectedSlug(targetSlug.trim(), notify: false);
    }
    if (widget.album != null) {
      _provider.setSelectedAlbumRecord(widget.album!, notify: false);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_provider.isConnected && !_provider.busy && !_provider.hasCompletedFullCardRead && _provider.files.isEmpty) {
        _provider.scan();
      }
    });
  }

  @override
  void dispose() {
    // Keeps active camera session alive when switching tabs or screens!
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UsbImportProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.usb_rounded, color: AppTheme.usbColor),
            SizedBox(width: 10),
            Text('USB Cable Import'),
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
          : _Disconnected(provider: provider),
    );
  }
}

class _Disconnected extends StatelessWidget {
  const _Disconnected({required this.provider});

  final UsbImportProvider provider;

  @override
  Widget build(BuildContext context) {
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
              provider.status ?? 'Scanning USB ports...',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (provider.lastSummary != null) _SummaryCard(text: provider.lastSummary!),
        if (!provider.isSupported)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'USB PTP import is available on Android and iOS devices.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          )
        else ...[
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
                        AppTheme.usbColor.withValues(alpha: 0.8),
                        AppTheme.usbColor.withValues(alpha: 0.4),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.usbColor.withValues(alpha: 0.3),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.usb_rounded, size: 42, color: Colors.white),
                ),
                const SizedBox(height: 18),
                Text(
                  'Plug in your DSLR / Mirrorless Camera',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'Connect your camera using a USB-C cable (or OTG adapter). Set camera USB mode to PTP.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose Connection Mode',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<CameraReadMode>(
                    segments: const [
                      ButtonSegment(
                        value: CameraReadMode.fullCard,
                        icon: Icon(Icons.grid_on_rounded, size: 18),
                        label: Text('Full Card Read'),
                      ),
                      ButtonSegment(
                        value: CameraReadMode.liveOnly,
                        icon: Icon(Icons.bolt_rounded, size: 18),
                        label: Text('Live Capture'),
                      ),
                    ],
                    selected: {provider.readMode},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        provider.setReadMode(set.first);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  provider.readMode == CameraReadMode.fullCard
                      ? 'Reads all existing photos on the card, then watches for new shots.'
                      : 'Instant start! Skips indexing existing SD card photos. Only receives newly captured live shots.',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.brandGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.brandGold.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppTheme.brandGold, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Camera Screen Preview Tip',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'In USB/PTP mode, cameras disable built-in LCD image review by default.',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Sony: PC Remote Settings -> PC Remote Save Destination -> PC + Camera\n'
                  '• Canon: Wired LAN/USB Settings -> Save Target -> Card + PC\n'
                  '• Or use FTP Live Tether mode for full camera screen LCD review while shooting.',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        if (provider.devices.length > 1) ...[
          const SizedBox(height: 20),
          Text(
            'Select Detected Camera Device',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final device in provider.devices)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.camera_rounded, color: AppTheme.usbColor),
                title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('PTP/MTP USB Device'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => provider.connect(device),
              ),
            ),
        ],
        if (provider.hasScanned && provider.devices.isEmpty && provider.error == null)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              'No USB camera detected. Ensure the camera is powered on and set to PTP mode.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: provider.isSupported ? provider.scan : null,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Scan USB Ports Again', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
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
              text,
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
    );
  }
}

