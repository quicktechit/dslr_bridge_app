import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/album_record.dart';
import '../../data/models/photo_record.dart';
import '../../providers/album_provider.dart';
import '../../providers/photo_library_provider.dart';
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
  List<PhotoRecord> _albumPhotos = [];
  bool _isLoading = true;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    if (widget.album.id == null) return;
    setState(() => _isLoading = true);
    final provider = context.read<AlbumProvider>();
    final photos = await provider.getPhotosForAlbum(widget.album.id!);
    if (mounted) {
      setState(() {
        _albumPhotos = photos;
        _isLoading = false;
      });
    }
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
                  _openScreen(const UsbImportScreen());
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
                  _openScreen(const WifiImportScreen());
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
              const SizedBox(height: 10),
              Divider(color: scheme.outlineVariant),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.collections_bookmark_rounded, color: scheme.primary),
                ),
                title: const Text(
                  'Assign Staged Photos',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Add unassigned photos from your local staging grid'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAssignStagedPhotosDialog();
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
    _loadPhotos();
  }

  void _showAssignStagedPhotosDialog() async {
    final library = context.read<PhotoLibraryProvider>();
    final available = library.photos.where((p) => p.albumId != widget.album.id).toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No unassigned photos in local staging.')),
      );
      return;
    }

    final Set<int> selectedForAlbum = {};

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Assign Staged Photos', style: TextStyle(fontWeight: FontWeight.w800)),
              content: SizedBox(
                width: double.maxFinite,
                height: 350,
                child: available.isEmpty
                    ? const Center(child: Text('No photos available'))
                    : GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: available.length,
                        itemBuilder: (context, index) {
                          final p = available[index];
                          final isSel = selectedForAlbum.contains(p.id);
                          return GestureDetector(
                            onTap: () {
                              setDialogState(() {
                                if (isSel) {
                                  selectedForAlbum.remove(p.id);
                                } else {
                                  if (p.id != null) selectedForAlbum.add(p.id!);
                                }
                              });
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: p.thumbnailPath != null && File(p.thumbnailPath!).existsSync()
                                      ? Image.file(File(p.thumbnailPath!), fit: BoxFit.cover)
                                      : Container(
                                          color: Colors.grey.shade800,
                                          child: const Icon(Icons.photo_rounded, color: Colors.white54),
                                        ),
                                ),
                                if (isSel)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandGold.withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppTheme.brandGold, width: 2),
                                    ),
                                    child: const Center(
                                      child: Icon(Icons.check_circle_rounded, color: Colors.white, size: 28),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: selectedForAlbum.isEmpty
                      ? null
                      : () async {
                          final albumProv = context.read<AlbumProvider>();
                          if (widget.album.id != null) {
                            await albumProv.assignPhotosToAlbum(
                              selectedForAlbum.toList(),
                              widget.album.id!,
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          _loadPhotos();
                        },
                  child: Text('Assign (${selectedForAlbum.length})'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteAlbum() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Album?'),
        content: Text('Are you sure you want to delete "${widget.album.name}"? Photos will remain in local staging.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted && widget.album.id != null) {
      await context.read<AlbumProvider>().deleteAlbum(widget.album.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.album.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Delete Album',
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            onPressed: _confirmDeleteAlbum,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadPhotos,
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
                        '${_albumPhotos.length} Photos in Album',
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
                if (_albumPhotos.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _openScreen(const ReviewScreen()),
                    icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: const Text('Review & Upload'),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_albumPhotos.isEmpty)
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
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemCount: _albumPhotos.length,
                itemBuilder: (context, index) {
                  final photo = _albumPhotos[index];
                  final isSel = _selectedIds.contains(photo.id);
                  return PhotoTile(
                    photo: photo,
                    selected: isSel,
                    onTap: () {
                      setState(() {
                        if (photo.id != null) {
                          if (isSel) {
                            _selectedIds.remove(photo.id);
                          } else {
                            _selectedIds.add(photo.id!);
                          }
                        }
                      });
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
