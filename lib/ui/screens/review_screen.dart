import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/photo_record.dart';
import '../../providers/photo_library_provider.dart';
import '../../providers/upload_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/photo_tile.dart';

/// Shared workflow: Review grid -> manual "Upload Selected" button.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<PhotoLibraryProvider>();
    final upload = context.watch<UploadProvider>();
    final items = library.visible;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Review & Upload'),
            Text(
              '${library.photos.length} photos staged in app',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Select all visible',
            icon: const Icon(Icons.select_all_rounded),
            onPressed: upload.isUploading ? null : library.selectAllVisible,
          ),
          IconButton(
            tooltip: 'Delete selected',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: upload.isUploading || library.selectedCount == 0
                ? null
                : () => _confirmDelete(context, library),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) async {
              if (value == 'clear') {
                final messenger = ScaffoldMessenger.of(context);
                final count = await library.clearUploadedFromDevice();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Freed up space: removed $count uploaded photo${count == 1 ? '' : 's'} from phone storage.'),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Free up space (remove uploaded)'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (upload.offline) OfflineBanner(onRetry: upload.retryAfterOffline),
          _FilterRow(library: library),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState()
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 160,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final photo = items[index];
                      return PhotoTile(
                        key: ValueKey(photo.id),
                        photo: photo,
                        selected: library.isSelected(photo.id!),
                        onTap: () {
                          if (photo.isUploadable) {
                            library.toggleSelected(photo.id!);
                          }
                        },
                      );
                    },
                  ),
          ),
          _BottomBar(library: library, upload: upload),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PhotoLibraryProvider library,
  ) async {
    final count = library.selectedCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Text('Delete $count photos?'),
          ],
        ),
        content: Text(
          'Remove $count selected photo${count == 1 ? '' : 's'} from this phone? '
          'Original files stay safely on the camera memory card.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete from Phone'),
          ),
        ],
      ),
    );
    if (confirmed == true) await library.deleteSelected();
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.library});

  final PhotoLibraryProvider library;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              avatar: Icon(
                Icons.collections_rounded,
                size: 16,
                color: library.filter == null ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
              ),
              label: Text('All (${library.photos.length})'),
              selected: library.filter == null,
              onSelected: (_) => library.setFilter(null),
            ),
          ),
          for (final source in PhotoSource.values) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(
                  _iconForSource(source),
                  size: 16,
                  color: library.filter == source ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                ),
                label: Text(
                  '${source.label} (${library.photos.where((p) => p.source == source).length})',
                ),
                selected: library.filter == source,
                onSelected: (_) => library.setFilter(source),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconForSource(PhotoSource source) {
    return switch (source) {
      PhotoSource.usb => Icons.usb_rounded,
      PhotoSource.ptpip => Icons.wifi_rounded,
      PhotoSource.ftp => Icons.podcasts_rounded,
    };
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.no_photography_outlined,
              size: 54,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No Photos Staged',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Import photos via USB, Wi-Fi or FTP first.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.library, required this.upload});

  final PhotoLibraryProvider library;
  final UploadProvider upload;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = library.selectedUploadable.length;
    final failed = library.failedCount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.outlineVariant.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (upload.isUploading) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      upload.message ??
                          'Uploading ${upload.finished} of ${upload.total} photos...',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: upload.cancel,
                    child: const Text('Cancel'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: upload.total == 0 ? null : upload.overallProgress,
                  minHeight: 8,
                ),
              ),
            ] else ...[
              if (upload.message != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          upload.message!,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: upload.dismissMessage,
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  if (failed > 0) ...[
                    OutlinedButton.icon(
                      onPressed: upload.retryFailed,
                      icon: const Icon(Icons.replay_rounded, color: Colors.orangeAccent),
                      label: Text('Retry Failed ($failed)'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: selected == 0 ? null : upload.uploadSelected,
                        style: FilledButton.styleFrom(
                          backgroundColor: selected > 0 ? AppTheme.brandGold : null,
                          foregroundColor: selected > 0 ? Colors.white : null,
                        ),
                        icon: const Icon(Icons.cloud_upload_rounded),
                        label: Text(
                          selected == 0
                              ? 'Upload Selected (0)'
                              : 'Upload Selected ($selected)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
