import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/album_record.dart';
import '../../data/models/create_album_request.dart';
import '../../providers/album_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/photo_library_provider.dart';
import '../widgets/studio_dashboard.dart';
import 'album_detail_screen.dart';

class HomeTabContent extends StatelessWidget {
  const HomeTabContent({
    super.key,
    required this.onOpenScreen,
    required this.onGoToProfile,
  });

  final ValueChanged<Widget> onOpenScreen;
  final VoidCallback onGoToProfile;

  void _showCreateAlbumModal(BuildContext context) {
    final nameController = TextEditingController();
    final venueController = TextEditingController(text: 'Doha, Qatar');
    final descriptionController = TextEditingController();
    final selectedDateNotifier = ValueNotifier<DateTime>(DateTime.now());
    final selectedLabelNotifier = ValueNotifier<String>('Wedding');
    final watermarkNotifier = ValueNotifier<bool>(true);

    final labelOptions = ['Wedding', 'Portrait', 'Event', 'Studio', 'Commercial', 'Nature', 'Other'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final scheme = Theme.of(context).colorScheme;
        final text = Theme.of(context).textTheme;

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
                        Icons.create_new_folder_rounded,
                        color: AppTheme.brandGold,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Create / Fetch Album (API)',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Album Name Input
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Album Name *',
                    hintText: 'e.g. John & Sarah Wedding',
                    prefixIcon: const Icon(Icons.folder_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Event Date Picker
                ValueListenableBuilder<DateTime>(
                  valueListenable: selectedDateNotifier,
                  builder: (context, selectedDate, _) {
                    return InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          selectedDateNotifier.value = picked;
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: scheme.outline),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_month_rounded, color: scheme.primary),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Event Date',
                                  style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatDateTime(selectedDate),
                                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const Spacer(),
                            const Icon(Icons.edit_calendar_rounded, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Category Selection
                Text(
                  'Label / Category',
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: selectedLabelNotifier,
                  builder: (context, selectedLabel, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: labelOptions.map((label) {
                        final isSelected = selectedLabel == label;
                        return ChoiceChip(
                          label: Text(label),
                          selected: isSelected,
                          selectedColor: AppTheme.brandGold.withValues(alpha: 0.25),
                          labelStyle: TextStyle(
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                            color: isSelected ? AppTheme.brandGold : scheme.onSurface,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              selectedLabelNotifier.value = label;
                            }
                          },
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Venue Input
                TextField(
                  controller: venueController,
                  decoration: InputDecoration(
                    labelText: 'Venue',
                    hintText: 'e.g. Doha, Qatar',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Description Input
                TextField(
                  controller: descriptionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'e.g. RAW capture photoshoot',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Watermark Switch
                ValueListenableBuilder<bool>(
                  valueListenable: watermarkNotifier,
                  builder: (context, watermarkEnabled, _) {
                    return SwitchListTile(
                      value: watermarkEnabled,
                      onChanged: (val) => watermarkNotifier.value = val,
                      title: const Text('Enable Watermark', style: TextStyle(fontWeight: FontWeight.w600)),
                      contentPadding: EdgeInsets.zero,
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Submit Button
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter an album name')),
                            );
                            return;
                          }

                          final slug = name
                              .toLowerCase()
                              .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                              .replaceAll(RegExp(r'^-+|-+$'), '');

                          final date = selectedDateNotifier.value;
                          final formattedDate =
                              '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

                          final request = CreateAlbumRequest(
                            slug: slug.isNotEmpty ? slug : 'album-${DateTime.now().millisecondsSinceEpoch}',
                            nameEn: name,
                            dateLabelEn: selectedLabelNotifier.value,
                            venueEn: venueController.text.trim().isNotEmpty ? venueController.text.trim() : 'Doha, Qatar',
                            eventDate: formattedDate,
                            descriptionEn: descriptionController.text.trim(),
                            watermarkEnabled: watermarkNotifier.value,
                          );

                          try {
                            final created = await context.read<AlbumProvider>().createOrGetAlbum(request);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (created != null && context.mounted) {
                              onOpenScreen(AlbumDetailScreen(album: created.toAlbumRecord()));
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error creating album: $e')),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandGold,
                          foregroundColor: AppTheme.darkWarmContrast,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          'Create via API',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<PhotoLibraryProvider>();
    final auth = context.watch<AuthProvider>();
    final albumProv = context.watch<AlbumProvider>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pending = library.pendingCount;
    final albums = albumProv.albums;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Authentication Banner check
        if (!auth.isLoggedIn) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.account_circle_outlined, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Cameraman not authenticated. Log in for cloud sync.',
                    style: text.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onGoToProfile,
                  child: const Text('Log In', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Studio Dashboard Cards
        StudioDashboard(
          pending: pending,
          uploaded: library.uploadedCount,
          failed: library.failedCount,
          total: library.photos.length,
        ),
        const SizedBox(height: 24),

        // Albums Section Title, Sync & Create Buttons
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.brandGold.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.photo_album_rounded,
                size: 18,
                color: AppTheme.brandGold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Studio Albums',
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Fetch Public Albums',
              icon: albumProv.isRemoteLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded, size: 20),
              onPressed: albumProv.isRemoteLoading
                  ? null
                  : () async {
                      await albumProv.fetchPublicAlbums();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              albumProv.remoteError != null
                                  ? 'Error fetching albums: ${albumProv.remoteError}'
                                  : 'Public albums synced successfully (${albumProv.publicAlbums.length} found)',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
            ),
            const SizedBox(width: 4),
            ElevatedButton.icon(
              onPressed: () => _showCreateAlbumModal(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.brandGold,
                foregroundColor: AppTheme.darkWarmContrast,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Create Album',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Public client albums loaded live from backend API.',
          style: text.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 16),

        // Album List View
        if (albumProv.isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (albums.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant, style: BorderStyle.solid),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.folder_open_rounded,
                  size: 48,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No Public Albums Found',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create an album via API or connect to network to fetch public client albums.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => albumProv.fetchPublicAlbums(),
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Refresh API'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () => _showCreateAlbumModal(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.brandGold,
                        foregroundColor: AppTheme.darkWarmContrast,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Create Album'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: albums.length,
            itemBuilder: (context, index) {
              final album = albums[index];
              return _AlbumCard(
                album: album,
                onTap: () => onOpenScreen(AlbumDetailScreen(album: album)),
              );
            },
          ),
        const SizedBox(height: 16),

        // Tethering Studio Tip Box
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.brandGold, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Workflow Tip',
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Select an album to choose USB, Wi-Fi, or FTP camera import options.',
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({
    required this.album,
    required this.onTap,
  });

  final AlbumRecord album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      color: scheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.brandGold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      album.label.toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: AppTheme.brandGold,
                        fontWeight: FontWeight.w800,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  if (album.code != null && album.code!.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        album.code!,
                        style: text.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    formatDateTime(album.date),
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10,),
              Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                    ),
                    child: album.coverPhotoPath != null && File(album.coverPhotoPath!).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(album.coverPhotoPath!),
                              fit: BoxFit.cover,
                            ),
                          )
                        : (album.coverThumbnailUrl != null && album.coverThumbnailUrl!.trim().isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: CachedNetworkImage(
                                  imageUrl: album.coverThumbnailUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(
                                    color: scheme.surfaceContainerHigh,
                                    child: const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Center(
                                    child: Icon(
                                      Icons.photo_album_rounded,
                                      color: AppTheme.brandGold,
                                      size: 32,
                                    ),
                                  ),
                                ),
                              )
                            : Center(
                                child: Icon(
                                  Icons.photo_album_rounded,
                                  color: AppTheme.brandGold,
                                  size: 32,
                                ),
                              )),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.name,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (album.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            album.description,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.photo_library_outlined, size: 14, color: scheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              '${album.photoCount} photos',
                              style: text.labelMedium?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (album.venue != null && album.venue!.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Icon(Icons.location_on_outlined, size: 14, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  album.venue!,
                                  style: text.labelMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
