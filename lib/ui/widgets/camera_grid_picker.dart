import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/file_types.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/remote_camera_file.dart';
import '../../providers/album_provider.dart';
import '../../providers/camera_browser_provider.dart';

/// "Browse the camera grid inside your app, check the photos you want and tap
/// Import to App." Works for any [CameraBrowserProvider].
class CameraGridPicker extends StatelessWidget {
  const CameraGridPicker({super.key, required this.provider});

  final CameraBrowserProvider provider;

  @override
  Widget build(BuildContext context) {
    final files = provider.files;
    final scheme = Theme.of(context).colorScheme;

    if (provider.busy) {
      return _Loading(provider: provider);
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(color: scheme.outlineVariant, width: 1),
            ),
          ),
          child: Column(
            children: [
              // Target Event Album Bar
              InkWell(
                onTap: provider.importing ? null : () => _showAlbumSelectionSheet(context, provider),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                        ? AppTheme.brandGold.withValues(alpha: 0.15)
                        : scheme.errorContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                          ? AppTheme.brandGold.withValues(alpha: 0.5)
                          : scheme.error.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_upload_rounded,
                        size: 20,
                        color: provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                            ? AppTheme.brandGold
                            : scheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Target Server Event Album',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10,
                                  ),
                            ),
                            Text(
                              provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                                  ? (provider.selectedAlbum != null
                                      ? '${provider.selectedAlbum!.displayName} (${provider.selectedSlug})'
                                      : 'Slug: ${provider.selectedSlug}')
                                  : 'Tap to select Event Album for Direct Upload',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                                        ? scheme.onSurface
                                        : scheme.error,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty
                              ? 'Change'
                              : 'Select',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.camera_alt_rounded, size: 18, color: scheme.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.connectionLabel ?? 'Connected Camera',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          provider.readMode == CameraReadMode.liveOnly
                              ? '${files.length} live shots captured'
                              : '${files.length} photos on card',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Camera LCD Preview Help',
                    icon: const Icon(Icons.help_outline_rounded),
                    onPressed: () => _showCameraPreviewHelp(context),
                  ),
                  IconButton(
                    tooltip: 'Reload card',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: provider.importing ? null : () => provider.loadFiles(force: true),
                  ),
                  TextButton.icon(
                    onPressed: provider.importing || files.isEmpty
                        ? null
                        : provider.selectAll,
                    icon: Icon(
                      provider.selectedCount == files.length && files.isNotEmpty
                          ? Icons.deselect_rounded
                          : Icons.select_all_rounded,
                      size: 18,
                    ),
                    label: Text(
                      provider.selectedCount == files.length && files.isNotEmpty
                          ? 'Deselect'
                          : 'Select all',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.emeraldGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.emeraldGreen.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.emeraldGreen,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.emeraldGreen.withValues(alpha: 0.8),
                                blurRadius: 6,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Live Tether Active',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppTheme.emeraldGreen,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: provider.importing ? null : () => provider.disconnect(),
                    icon: const Icon(Icons.screen_rotation_rounded, size: 14, color: AppTheme.brandGold),
                    label: const Text(
                      'Release PTP for Camera Playback',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    'Auto-import',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 2),
                  SizedBox(
                    height: 24,
                    child: Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: provider.autoImportLive,
                        onChanged: provider.importing
                            ? null
                            : (val) => provider.setAutoImportLive(val),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Release PTP after shot',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 2),
                  SizedBox(
                    height: 24,
                    child: Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: provider.releasePtpAfterCapture,
                        onChanged: provider.importing
                            ? null
                            : (val) => provider.setReleasePtpAfterCapture(val),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<CameraReadMode>(
                      segments: const [
                        ButtonSegment(
                          value: CameraReadMode.fullCard,
                          icon: Icon(Icons.grid_on_rounded, size: 16),
                          label: Text('Full Card Read', style: TextStyle(fontSize: 11)),
                        ),
                        ButtonSegment(
                          value: CameraReadMode.liveOnly,
                          icon: Icon(Icons.bolt_rounded, size: 16),
                          label: Text('Live Capture Only', style: TextStyle(fontSize: 11)),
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
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: files.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        provider.readMode == CameraReadMode.liveOnly
                            ? Icons.bolt_rounded
                            : Icons.photo_library_outlined,
                        size: 64,
                        color: provider.readMode == CameraReadMode.liveOnly
                            ? AppTheme.emeraldGreen
                            : scheme.outline,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        provider.readMode == CameraReadMode.liveOnly
                            ? 'Live Capture Mode Active'
                            : 'No photos found on the camera card.',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          provider.readMode == CameraReadMode.liveOnly
                              ? 'Take a photo on your camera. It will appear on screen instantly!'
                              : 'Connect a camera card with photos or switch to Live Capture mode.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                      if (provider.readMode == CameraReadMode.liveOnly) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => provider.setReadMode(CameraReadMode.fullCard),
                          icon: const Icon(Icons.grid_on_rounded),
                          label: const Text('Load All Card Photos'),
                        ),
                      ],
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 140,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: files.length,
                  itemBuilder: (context, index) {
                    final file = files[index];
                    return _CameraTile(
                      key: ValueKey(file.id),
                      file: file,
                      provider: provider,
                      selected: provider.isSelected(file.id),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            border: Border(
              top: BorderSide(color: scheme.outlineVariant, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.outlineVariant.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: provider.importing
                ? _ImportProgress(provider: provider)
                : SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: provider.selectedCount == 0
                          ? null
                          : () {
                              if (provider.isDirectUploadMode &&
                                  (provider.selectedSlug == null || provider.selectedSlug!.isEmpty)) {
                                _showAlbumSelectionSheet(context, provider);
                              } else {
                                provider.importSelected();
                              }
                            },
                      icon: Icon(
                        provider.isDirectUploadMode
                            ? Icons.cloud_upload_rounded
                            : Icons.download_rounded,
                      ),
                      label: Text(
                        provider.selectedCount == 0
                            ? (provider.isDirectUploadMode
                                ? 'Select photos to upload'
                                : 'Select photos to import')
                            : (provider.isDirectUploadMode
                                ? 'Upload to Server (${provider.selectedCount})'
                                : 'Import to App (${provider.selectedCount})'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.provider});

  final CameraBrowserProvider provider;

  @override
  Widget build(BuildContext context) {
    final total = provider.listTotal;
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                value: total > 0 ? provider.listDone / total : null,
                strokeWidth: 4,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              provider.status ?? 'Scanning camera memory...',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (total > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Read ${provider.listDone} of $total objects',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportProgress extends StatelessWidget {
  const _ImportProgress({required this.provider});

  final CameraBrowserProvider provider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final overall = provider.importTotal == 0
        ? 0.0
        : (provider.importDone + provider.fileProgress) / provider.importTotal;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                provider.isDirectUploadMode
                    ? 'Uploading ${provider.importDone + 1} of ${provider.importTotal}'
                      '${provider.selectedSlug != null && provider.selectedSlug!.isNotEmpty ? ' (${provider.selectedSlug})' : ''}'
                      '${provider.currentFile == null ? '' : ' · ${provider.currentFile}'}'
                    : 'Importing ${provider.importDone + 1} of ${provider.importTotal}'
                      '${provider.currentFile == null ? '' : ' · ${provider.currentFile}'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${(overall * 100).toInt()}%',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: overall.clamp(0.0, 1.0),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

class _CameraTile extends StatefulWidget {
  const _CameraTile({
    super.key,
    required this.file,
    required this.provider,
    required this.selected,
  });

  final RemoteCameraFile file;
  final CameraBrowserProvider provider;
  final bool selected;

  @override
  State<_CameraTile> createState() => _CameraTileState();
}

class _CameraTileState extends State<_CameraTile> {
  late Future<Uint8List?> _thumbnail;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  void _loadThumbnail() {
    final isNew = widget.provider.newFileIds.contains(widget.file.id);
    _thumbnail = widget.provider.thumbnailFor(
      widget.file,
      highPriority: isNew,
    );
  }

  @override
  void didUpdateWidget(covariant _CameraTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.id != widget.file.id) {
      _loadThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isRaw = isRawFile(widget.file.name);
    final isNew = widget.provider.newFileIds.contains(widget.file.id);
    final isUploaded = widget.provider.isUploaded(widget.file.id);
    final badgeColor = isRaw ? AppTheme.rawBadge : AppTheme.jpgBadge;

    return GestureDetector(
      onTap: widget.provider.importing
          ? null
          : () => widget.provider.toggle(widget.file.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.selected
                ? scheme.primary
                : (isUploaded
                    ? AppTheme.emeraldGreen
                    : (isNew ? AppTheme.emeraldGreen : Colors.transparent)),
            width: widget.selected ? 3 : ((isUploaded || isNew) ? 2 : 0),
          ),
          boxShadow: [
            if (widget.selected)
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.35),
                blurRadius: 8,
              )
            else if (isUploaded || isNew)
              BoxShadow(
                color: AppTheme.emeraldGreen.withValues(alpha: 0.4),
                blurRadius: 8,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: scheme.surfaceContainerHigh,
                child: FutureBuilder<Uint8List?>(
                  future: _thumbnail,
                  builder: (context, snapshot) {
                    final bytes = snapshot.data;
                    if (bytes != null && bytes.isNotEmpty) {
                      return Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    return Icon(
                      isRaw ? Icons.raw_on_rounded : Icons.image_outlined,
                      color: scheme.onSurfaceVariant,
                      size: 32,
                    );
                  },
                ),
              ),
              const Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 40,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xCC1A1612), Colors.transparent],
                    ),
                  ),
                ),
              ),
              if (isNew)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.emeraldGreen,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x661A1612),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Text(
                      'LIVE NEW',
                      style: TextStyle(
                        color: AppTheme.darkWarmContrast,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              if (isUploaded)
                Positioned(
                  top: isNew ? 26 : 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.emeraldGreen,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x661A1612),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_done_rounded, size: 10, color: AppTheme.darkWarmContrast),
                        SizedBox(width: 3),
                        Text(
                          'UPLOADED',
                          style: TextStyle(
                            color: AppTheme.darkWarmContrast,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 4,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        formatBadge(widget.file.name),
                        style: const TextStyle(
                          color: AppTheme.darkWarmContrast,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        formatBytes(widget.file.size),
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.selected
                        ? scheme.primary
                        : (isUploaded ? AppTheme.emeraldGreen : const Color(0x771A1612)),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: widget.selected
                      ? Icon(Icons.check_rounded, size: 14, color: scheme.onPrimary)
                      : (isUploaded
                          ? const Icon(Icons.cloud_done_rounded, size: 12, color: AppTheme.darkWarmContrast)
                          : null),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showCameraPreviewHelp(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final text = Theme.of(context).textTheme;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).padding.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.help_outline_rounded, color: AppTheme.brandGold, size: 24),
                const SizedBox(width: 10),
                Text(
                  'Camera LCD Preview Guide',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Why is the camera screen dark after capturing photos in USB/PTP mode?',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'When connected via USB PTP, cameras automatically switch into Host Control mode. By default, camera firmware disables built-in LCD image review to prioritize USB data output.',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 16),
            Text(
              'How to enable Image Review on your Camera LCD:',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _buildHelpRow(
              context,
              brand: 'Sony',
              setting: 'Menu -> Network/USB -> PC Remote Settings -> Set "PC Remote Save Destination" to "PC + Camera"',
            ),
            const SizedBox(height: 6),
            _buildHelpRow(
              context,
              brand: 'Canon',
              setting: 'Menu -> Wired LAN/USB settings -> Set "Save Target" to "Card + PC"',
            ),
            const SizedBox(height: 6),
            _buildHelpRow(
              context,
              brand: 'Nikon',
              setting: 'Playback Menu -> Set "Image Review" to ON & Dual Save',
            ),
            const SizedBox(height: 6),
            _buildHelpRow(
              context,
              brand: 'Fujifilm',
              setting: 'Setup -> Connection Setting -> PC Auto Save -> Set to "SD Card + PC"',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.ftpColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.ftpColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.podcasts_rounded, color: AppTheme.ftpColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Need full camera screen preview while shooting? Use FTP Live Tether mode instead of USB!',
                      style: text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildHelpRow(BuildContext context, {required String brand, required String setting}) {
  final scheme = Theme.of(context).colorScheme;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          brand,
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          setting,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                height: 1.3,
              ),
        ),
      ),
    ],
  );
}

void _showAlbumSelectionSheet(BuildContext context, CameraBrowserProvider provider) {
  final albumProv = context.read<AlbumProvider>();
  final slugController = TextEditingController(text: provider.selectedSlug ?? '');

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final scheme = Theme.of(context).colorScheme;
      final text = Theme.of(context).textTheme;

      return StatefulBuilder(
        builder: (context, setModalState) {
          final publicAlbums = albumProv.publicAlbums;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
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
                        child: Text(
                          'Select Target Event Album',
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Direct upload to: /api/v1/studio/events/<slug>/photos/upload/',
                    style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),

                  // Custom Slug input field
                  TextField(
                    controller: slugController,
                    decoration: InputDecoration(
                      labelText: 'Event Slug *',
                      hintText: 'e.g. wedding-2025-john-sarah',
                      prefixIcon: const Icon(Icons.link_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.check_circle_rounded, color: AppTheme.emeraldGreen),
                        onPressed: () {
                          final typed = slugController.text.trim();
                          if (typed.isNotEmpty) {
                            provider.setSelectedSlug(typed);
                            Navigator.of(ctx).pop();
                          }
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (publicAlbums.isNotEmpty) ...[
                    Text(
                      'Or Select From Studio Albums:',
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: publicAlbums.length,
                        itemBuilder: (ctx, idx) {
                          final album = publicAlbums[idx];
                          final isSelected = provider.selectedSlug == album.slug;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            color: isSelected
                                ? scheme.primaryContainer.withValues(alpha: 0.6)
                                : scheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.folder_special_rounded,
                                color: isSelected ? scheme.primary : AppTheme.brandGold,
                              ),
                              title: Text(
                                album.displayName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurface,
                                ),
                              ),
                              subtitle: Text(
                                'Slug: ${album.slug} · Photos: ${album.photoCount}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: isSelected
                                  ? Icon(Icons.check_circle_rounded, color: scheme.primary)
                                  : const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                provider.setSelectedAlbum(album);
                                Navigator.of(ctx).pop();
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        final typed = slugController.text.trim();
                        if (typed.isNotEmpty) {
                          provider.setSelectedSlug(typed);
                          Navigator.of(ctx).pop();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter or select an event slug.'),
                            ),
                          );
                        }
                      },
                      child: const Text('Confirm Target Event Album'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}


