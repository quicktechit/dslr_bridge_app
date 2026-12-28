import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.isEmbedded = false});

  final bool isEmbedded;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _ftpUser;
  late final TextEditingController _ftpPort;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsProvider>();
    _ftpUser = TextEditingController(text: s.ftpUser);
    _ftpPort = TextEditingController(text: '${s.ftpPort}');
  }

  @override
  void dispose() {
    _ftpUser.dispose();
    _ftpPort.dispose();
    super.dispose();
  }

  Future<void> _saveFtp() async {
    final settings = context.read<SettingsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final port = int.tryParse(_ftpPort.text.trim());
    if (port == null || port < 1024 || port > 65535) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Use a port between 1024 and 65535')),
      );
      return;
    }
    await settings.saveFtp(user: _ftpUser.text, port: port);
    messenger.showSnackBar(const SnackBar(content: Text('FTP server settings saved')));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final listView = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // FTP Server Configuration Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.podcasts_rounded, color: AppTheme.ftpColor),
                  const SizedBox(width: 10),
                  Text(
                    'FTP Server Configuration',
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _ftpUser,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _ftpPort,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Port',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_rounded, size: 20, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Server Password',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                          SelectableText(
                            settings.ftpPassword,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: settings.regenerateFtpPassword,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Regenerate'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _saveFtp,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save FTP Settings'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Note: Updating these credentials requires updating your camera\'s FTP profile.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );

    if (widget.isEmbedded) {
      return listView;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
      body: listView,
    );
  }
}
