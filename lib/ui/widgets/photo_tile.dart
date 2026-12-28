import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/photo_record.dart';
import '../../providers/upload_provider.dart';
import 'source_badge.dart';

/// One cell of the Review grid: thumbnail, size, format badge, source tag,
/// and upload status.
class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    required this.photo,
    required this.selected,
    required this.onTap,
  });

  final PhotoRecord photo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = context.select<UploadProvider, double?>(
      (u) => photo.id == null ? null : u.progressFor(photo.id!),
    );

    final isRaw = photo.isRaw;
    final badgeColor = isRaw ? AppTheme.rawBadge : AppTheme.jpgBadge;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: selected ? 3 : 0,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.4),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _Preview(photo: photo),
              // Top shadow gradient
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x991A1612), Colors.transparent],
                    ),
                  ),
                ),
              ),
              // Bottom shadow gradient
              const Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xDD1A1612), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned(top: 8, left: 8, child: SourceBadge(photo.source)),
              Positioned(
                top: 8,
                right: 8,
                child: _SelectionMark(selected: selected),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            photo.formatBadge,
                            style: const TextStyle(
                              color: AppTheme.darkWarmContrast,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            formatBytes(photo.fileSize),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _StatusIcon(status: photo.status),
                      ],
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.photo});

  final PhotoRecord photo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      color: scheme.surfaceContainerHigh,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              photo.isRaw ? Icons.raw_on_rounded : Icons.camera_alt_rounded,
              size: 36,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 4),
            Text(
              photo.formatBadge,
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

    final thumb = photo.thumbnailPath;
    final String? path = (thumb != null && File(thumb).existsSync())
        ? thumb
        : (photo.canPreviewOriginal && photo.localPath.isNotEmpty && File(photo.localPath).existsSync()
            ? photo.localPath
            : null);

    if (path != null) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: 400,
        errorBuilder: (context, error, stack) => placeholder,
      );
    }

    final remoteUrl = photo.remoteThumbnailUrl ?? photo.remotePreviewUrl;
    if (remoteUrl != null && remoteUrl.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: remoteUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => placeholder,
        errorWidget: (context, url, error) => placeholder,
      );
    }

    return placeholder;
  }
}

class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : const Color(0x771A1612),
        border: Border.all(
          color: selected ? Colors.white : Colors.white70,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandGold.withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 14, color: scheme.onPrimary)
          : null,
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final PhotoStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case PhotoStatus.staged:
        return const SizedBox.shrink();
      case PhotoStatus.queued:
        return const Icon(Icons.schedule_rounded, size: 16, color: Colors.white70);
      case PhotoStatus.uploading:
        return const Icon(Icons.cloud_upload_rounded, size: 16, color: Colors.white);
      case PhotoStatus.uploaded:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            color: AppTheme.emeraldGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, size: 12, color: AppTheme.darkWarmContrast),
        );
      case PhotoStatus.failed:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            color: Colors.redAccent,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
        );
    }
  }
}
