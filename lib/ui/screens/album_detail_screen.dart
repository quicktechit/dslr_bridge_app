import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/album_record.dart';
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
