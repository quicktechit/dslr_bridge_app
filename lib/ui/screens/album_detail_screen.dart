import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/album_record.dart';
import '../../data/models/event_qr_link.dart';
import '../../providers/album_provider.dart';
import '../widgets/photo_tile.dart';
import '../widgets/source_card.dart';
import 'ftp_receive_screen.dart';
import 'review_screen.dart';
import 'usb_import_screen.dart';
import 'wifi_import_screen.dart';

class AlbumDetailScreen extends StatefulWidget {
  const AlbumDetailScreen({
    super.key,
    required this.album,
  });

  final AlbumRecord album;

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  final ValueNotifier<Set<int>> _selectedIds = ValueNotifier<Set<int>>({});

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AlbumProvider>().loadPhotosForAlbum(widget.album);
      }
    });
  }

  @override
  void dispose() {
    _selectedIds.dispose();
    super.dispose();
  }

  Future<void> _refreshPhotos() async {
    await context.read<AlbumProvider>().loadPhotosForAlbum(widget.album);
  }

  void _showImportBottomSheet() {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.brandGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.cloud_upload_rounded,
                      color: AppTheme.brandGold,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload / Import Options',
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Choose camera tethering mode for "${widget.album.name}"',
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SourceCard(
                icon: Icons.usb_rounded,
                title: 'USB Cable (PTP / MTP)',
                subtitle: 'Wired high-speed import via USB-C or OTG adapter',
                tag: 'OTG WIRED',
                badgeColor: AppTheme.usbColor,
                onTap: () {
                  Navigator.pop(ctx);
                  _openScreen(UsbImportScreen(album: widget.album, slug: widget.album.slug));
                },
              ),
              SourceCard(
                icon: Icons.wifi_rounded,
                title: 'Wi-Fi Direct (PTP / IP)',
                subtitle: 'Browse and pull photos wirelessly over camera Wi-Fi',
                tag: 'WIRELESS',
                badgeColor: AppTheme.wifiColor,
                onTap: () {
                  Navigator.pop(ctx);
                  _openScreen(WifiImportScreen(album: widget.album, slug: widget.album.slug));
                },
              ),
              SourceCard(
                icon: Icons.podcasts_rounded,
                title: 'FTP Live Tether',
                subtitle: 'Embedded phone FTP server. Camera pushes live shots',
                tag: 'LIVE PUSH',
                badgeColor: AppTheme.ftpColor,
                onTap: () {
                  Navigator.pop(ctx);
                  _openScreen(const FtpReceiveScreen());
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showQrLinksBottomSheet() {
    final scheme = Theme.of(context).colorScheme;
    final eventId = widget.album.remoteId ??
        widget.album.slug ??
        widget.album.code ??
        widget.album.id?.toString() ??
        '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _QrShareBottomSheet(
        albumName: widget.album.name,
        eventId: eventId,
      ),
    );
  }

  void _openScreen(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    _refreshPhotos();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final albumProv = context.watch<AlbumProvider>();
    final photos = albumProv.activeAlbumPhotos;
    final isLoading = albumProv.isAlbumPhotosLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.album.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'View Event QR Links',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: _showQrLinksBottomSheet,
          ),
          IconButton(
            tooltip: 'Refresh Photos from API',
            icon: const Icon(Icons.sync_rounded),
            onPressed: _refreshPhotos,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshPhotos,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            // Album Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    scheme.surfaceContainerHigh,
                    scheme.surfaceContainerLow,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.brandGold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.brandGold.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          widget.album.label.toUpperCase(),
                          style: text.labelSmall?.copyWith(
                            color: AppTheme.brandGold,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      if (widget.album.code != null && widget.album.code!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.album.code!,
                            style: text.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Icon(Icons.calendar_today_rounded, size: 14, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        formatDateTime(widget.album.date),
                        style: text.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.album.name,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (widget.album.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.album.description,
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.photo_library_rounded, size: 16, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        '${photos.length} Photos in Album',
                        style: text.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Photos Grid Section
            Row(
              children: [
                Text(
                  'Album Media Grid',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                if (photos.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _openScreen(const ReviewScreen()),
                    icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: const Text('Review & Upload'),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (photos.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: scheme.outlineVariant, style: BorderStyle.solid),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.photo_album_outlined,
                      size: 56,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Photos in this Album',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap "Upload / Import Media" below to tether your camera and import shots into this album.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _showImportBottomSheet,
                      icon: const Icon(Icons.add_a_photo_rounded),
                      label: const Text('Import Media Now'),
                    ),
                  ],
                ),
              )
            else
              ValueListenableBuilder<Set<int>>(
                valueListenable: _selectedIds,
                builder: (context, selectedIds, _) {
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: photos.length,
                    itemBuilder: (context, index) {
                      final photo = photos[index];
                      final isSel = selectedIds.contains(photo.id);
                      return PhotoTile(
                        photo: photo,
                        selected: isSel,
                        onTap: () {
                          final updated = Set<int>.from(_selectedIds.value);
                          if (photo.id != null) {
                            if (isSel) {
                              updated.remove(photo.id);
                            } else {
                              updated.add(photo.id!);
                            }
                            _selectedIds.value = updated;
                          }
                        },
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showImportBottomSheet,
        backgroundColor: AppTheme.brandGold,
        foregroundColor: AppTheme.darkWarmContrast,
        icon: const Icon(Icons.cloud_upload_rounded),
        label: const Text(
          'Upload / Import Media',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.2),
        ),
      ),
    );
  }
}

class _QrShareBottomSheet extends StatefulWidget {
  const _QrShareBottomSheet({
    required this.albumName,
    required this.eventId,
  });

  final String albumName;
  final String eventId;

  @override
  State<_QrShareBottomSheet> createState() => _QrShareBottomSheetState();
}

class _QrShareBottomSheetState extends State<_QrShareBottomSheet> {
  late final ValueNotifier<int> _selectedMinutes;
  late final ValueNotifier<bool> _isGenerating;
  late final ValueNotifier<EventQrLink?> _activeQrLink;
  late final ValueNotifier<Set<int>> _revokingLinkIds;
  late final ValueNotifier<List<EventQrLink>> _qrLinks;
  late final ValueNotifier<bool> _isLoadingLinks;
  late final ValueNotifier<String?> _error;

  static const _presets = [
    {'label': '1 Hour', 'mins': 60},
    {'label': '6 Hours', 'mins': 360},
    {'label': '24 Hours', 'mins': 1440},
    {'label': '7 Days', 'mins': 10080},
    {'label': '30 Days', 'mins': 43200},
  ];

  @override
  void initState() {
    super.initState();
    _selectedMinutes = ValueNotifier<int>(1440);
    _isGenerating = ValueNotifier<bool>(false);
    _activeQrLink = ValueNotifier<EventQrLink?>(null);
    _revokingLinkIds = ValueNotifier<Set<int>>({});
    _qrLinks = ValueNotifier<List<EventQrLink>>([]);
    _isLoadingLinks = ValueNotifier<bool>(true);
    _error = ValueNotifier<String?>(null);

    _loadLinks();
  }

  @override
  void dispose() {
    _selectedMinutes.dispose();
    _isGenerating.dispose();
    _activeQrLink.dispose();
    _revokingLinkIds.dispose();
    _qrLinks.dispose();
    _isLoadingLinks.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _loadLinks() async {
    _isLoadingLinks.value = true;
    _error.value = null;
    try {
      final links = await context.read<AlbumProvider>().fetchEventQrLinks(widget.eventId);
      _qrLinks.value = links;
      if (_activeQrLink.value == null && links.isNotEmpty) {
        _activeQrLink.value = links.firstWhere(
          (l) => !l.isRevoked,
          orElse: () => links.first,
        );
      }
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoadingLinks.value = false;
    }
  }

  Future<void> _handleGenerateQr() async {
    if (_isGenerating.value) return;
    _isGenerating.value = true;
    try {
      final newLink = await context.read<AlbumProvider>().createEventQrLink(
            eventId: widget.eventId,
            expiresInMinutes: _selectedMinutes.value,
          );
      _activeQrLink.value = newLink;
      await _loadLinks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR Code generated successfully!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate QR Code: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      _isGenerating.value = false;
    }
  }

  Future<void> _handleRevoke(int linkId) async {
    final currentRevoking = Set<int>.from(_revokingLinkIds.value)..add(linkId);
    _revokingLinkIds.value = currentRevoking;
    try {
      await context.read<AlbumProvider>().revokeEventQrLink(
            eventId: widget.eventId,
            linkId: linkId,
          );
      await _loadLinks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR Link revoked successfully.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to revoke QR Link: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      final updatedRevoking = Set<int>.from(_revokingLinkIds.value)..remove(linkId);
      _revokingLinkIds.value = updatedRevoking;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: ListView(
            controller: scrollController,
            children: [
              // Top Handle Bar
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header Row
              Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    color: Color(0xFF0F172A),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'QR Access & Share — ${widget.albumName}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: Color(0xFF94A3B8),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Text(
                'Generate a time-limited QR code for clients to open this album.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 18),

              // Valid Duration Section Header
              const Text(
                'Valid Duration',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 8),

              // Duration Presets Row
              ValueListenableBuilder<int>(
                valueListenable: _selectedMinutes,
                builder: (context, currentMins, _) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _presets.map((p) {
                        final label = p['label'] as String;
                        final mins = p['mins'] as int;
                        final isSelected = currentMins == mins;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () {
                              _selectedMinutes.value = mins;
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.amberGold
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.amberGold
                                      : const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Generate Button Row
              Row(
                children: [
                  const Spacer(),
                  ValueListenableBuilder<bool>(
                    valueListenable: _isGenerating,
                    builder: (context, generating, _) {
                      return ElevatedButton.icon(
                        onPressed: generating ? null : _handleGenerateQr,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.amberGold,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 11,
                          ),
                        ),
                        icon: generating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.qr_code_2_rounded,
                                size: 18,
                              ),
                        label: Text(
                          generating ? 'Generating...' : 'Generate New QR',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Active QR Card Section
              ValueListenableBuilder<EventQrLink?>(
                valueListenable: _activeQrLink,
                builder: (context, activeLink, _) {
                  if (activeLink == null) return const SizedBox.shrink();

                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            // Centered QR Code Image
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: QrImageView(
                                  data: activeLink.shareUrl,
                                  version: QrVersions.auto,
                                  size: 180.0,
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Expiry Text
                            Text(
                              'Expires: ${formatDateTimeFull(activeLink.expiresAt)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Share URL Container
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: SelectableText(
                                activeLink.shareUrl,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  color: Color(0xFF334155),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Action Buttons Row
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: activeLink.shareUrl),
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Share link copied to clipboard!',
                                          ),
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      foregroundColor: const Color(0xFF334155),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.copy_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Copy Link',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: activeLink.shareUrl),
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'QR Share URL copied to clipboard!',
                                          ),
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      foregroundColor: const Color(0xFF334155),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.download_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Download PNG',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: activeLink.shareUrl),
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Share link copied for sharing!',
                                          ),
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF059669),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.share_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Share',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),

              // Recent QR Links List Section
              const Text(
                'Recent QR Links',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,

                ),
              ),
              const SizedBox(height: 8),

              ValueListenableBuilder<bool>(
                valueListenable: _isLoadingLinks,
                builder: (context, isLoading, _) {
                  if (isLoading) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  return ValueListenableBuilder<String?>(
                    valueListenable: _error,
                    builder: (context, errorText, _) {
                      if (errorText != null) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Failed to load QR links: $errorText',
                                style: TextStyle(
                                  color: scheme.error,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: _loadLinks,
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }

                      return ValueListenableBuilder<List<EventQrLink>>(
                        valueListenable: _qrLinks,
                        builder: (context, links, _) {
                          if (links.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  'No QR links found for this event.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            );
                          }

                          return ValueListenableBuilder<Set<int>>(
                            valueListenable: _revokingLinkIds,
                            builder: (context, revokingSet, _) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: List.generate(links.length, (idx) {
                                    final link = links[idx];
                                    final isRevoked = link.isRevoked;
                                    final isRevoking =
                                        revokingSet.contains(link.id);

                                    return Column(
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            _activeQrLink.value = link;
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            child: Row(
                                              children: [
                                                // Badge
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isRevoked
                                                        ? const Color(0xFFFDE8E8)
                                                        : const Color(0xFFDEF7EC),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    isRevoked
                                                        ? 'Revoked'
                                                        : 'Active',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: isRevoked
                                                          ? const Color(0xFF9B1C1C)
                                                          : const Color(
                                                              0xFF03543F),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  'Expires ${formatDateTimeFull(link.expiresAt)}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF334155),
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (!isRevoked)
                                                  OutlinedButton.icon(
                                                    onPressed: isRevoking
                                                        ? null
                                                        : () => _handleRevoke(
                                                              link.id,
                                                            ),
                                                    style: OutlinedButton.styleFrom(
                                                      side: const BorderSide(
                                                        color: Color(0xFFFBD5D5),
                                                      ),
                                                      backgroundColor:
                                                          const Color(0xFFFFF5F5),
                                                      foregroundColor:
                                                          const Color(0xFFF05252),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(6),
                                                      ),
                                                    ),
                                                    icon: isRevoking
                                                        ? const SizedBox(
                                                            width: 12,
                                                            height: 12,
                                                            child: CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Color(
                                                                0xFFF05252,
                                                              ),
                                                            ),
                                                          )
                                                        : const Icon(
                                                            Icons
                                                                .do_not_disturb_on_outlined,
                                                            size: 14,
                                                            color: Color(
                                                              0xFFF05252,
                                                            ),
                                                          ),
                                                    label: Text(
                                                      isRevoking
                                                          ? 'Revoking...'
                                                          : 'Revoke',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w600,
                                                        color: Color(0xFFF05252),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (idx < links.length - 1)
                                          const Divider(
                                            height: 1,
                                            thickness: 1,
                                            color: Color(0xFFE2E8F0),
                                          ),
                                      ],
                                    );
                                  }),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
