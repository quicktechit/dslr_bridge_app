import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/album_record.dart';
import '../../providers/usb_import_provider.dart';
import '../widgets/camera_grid_picker.dart';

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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  color: AppTheme.usbColor,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                provider.status ?? 'Scanning USB ports...',
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Searching for connected DSLR / Mirrorless camera',
                style: text.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
              style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: scheme.surfaceContainerLow,
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.usbColor,
                        AppTheme.usbColor.withValues(alpha: 0.6),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.usbColor.withValues(alpha: 0.35),
                        blurRadius: 20,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.usb_rounded, size: 44, color: Colors.white),
                ),
                const SizedBox(height: 20),
                Text(
                  'Plug in your Camera',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Connect your DSLR / Mirrorless camera with a USB-C cable or OTG adapter. Set your camera USB mode to PTP.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.brandGold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.brandGold.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.brandGold.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.tips_and_updates_rounded, color: AppTheme.brandGold, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Camera Screen Preview Tip',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'In USB/PTP mode, cameras disable built-in LCD image review by default.',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '• Nikon: Application Mode (0xD1F0=1) auto-enabled for LCD preview.\n'
                  '• Sony: PC Remote Settings -> PC Remote Save Destination -> PC + Camera\n'
                  '• Canon: Wired LAN/USB Settings -> Save Target -> Card + PC\n'
                  '• Or use FTP Live Tether mode for full camera screen LCD review.',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (provider.error != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    provider.error!,
                    style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (provider.devices.length > 1) ...[
          const SizedBox(height: 24),
          Text(
            'Select Detected Camera Device',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final device in provider.devices)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.usbColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_rounded, color: AppTheme.usbColor, size: 20),
                ),
                title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('PTP/MTP USB Device', style: TextStyle(fontSize: 12)),
                trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: scheme.onSurfaceVariant),
                onTap: () => provider.connect(device),
              ),
            ),
        ],
        if (provider.hasScanned && provider.devices.isEmpty && provider.error == null)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              'No USB camera detected. Ensure the camera is powered on and set to PTP mode.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
            ),
          ),
        const SizedBox(height: 28),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: provider.isSupported ? provider.scan : null,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Scan USB Ports Again', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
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
        ],
      ),
    );
  }
}

