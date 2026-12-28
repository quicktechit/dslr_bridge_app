import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/cameraman_profile.dart';
import '../../providers/auth_provider.dart';
import 'info_row.dart';

/// Card displaying cameraman information and allowing inline edits.
class CameramanInfoCard extends StatefulWidget {
  const CameramanInfoCard({
    super.key,
    required this.auth,
    required this.profile,
  });

  final AuthProvider auth;
  final CameramanProfile profile;

  @override
  State<CameramanInfoCard> createState() => _CameramanInfoCardState();
}

class _CameramanInfoCardState extends State<CameramanInfoCard> {
  final _formKey = GlobalKey<FormState>();
  final ValueNotifier<bool> _isEditingNotifier = ValueNotifier<bool>(false);

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.auth.firstName ?? '');
    _lastNameController = TextEditingController(text: widget.auth.lastName ?? '');
    _emailController = TextEditingController(text: widget.auth.email ?? '');
  }

  @override
  void didUpdateWidget(covariant CameramanInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditingNotifier.value) {
      if (oldWidget.auth.firstName != widget.auth.firstName) {
        _firstNameController.text = widget.auth.firstName ?? '';
      }
      if (oldWidget.auth.lastName != widget.auth.lastName) {
        _lastNameController.text = widget.auth.lastName ?? '';
      }
      if (oldWidget.auth.email != widget.auth.email) {
        _emailController.text = widget.auth.email ?? '';
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _isEditingNotifier.dispose();
    super.dispose();
  }

  void _toggleEditing(bool isEditing) {
    if (isEditing) {
      // Revert edits on cancel
      _firstNameController.text = widget.auth.firstName ?? '';
      _lastNameController.text = widget.auth.lastName ?? '';
      _emailController.text = widget.auth.email ?? '';
    }
    _isEditingNotifier.value = !isEditing;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: _isEditingNotifier,
        builder: (context, isEditing, _) {
          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.badge_rounded, color: scheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Cameraman Information',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _toggleEditing(isEditing),
                      icon: Icon(
                        isEditing ? Icons.close_rounded : Icons.edit_rounded,
                        size: 16,
                      ),
                      label: Text(isEditing ? 'Cancel' : 'Edit'),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),

                if (isEditing) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: 'First Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(
                            labelText: 'Last Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: widget.auth.isLoading
                          ? null
                          : () async {
                              FocusScope.of(context).unfocus();
                              if (!_formKey.currentState!.validate()) return;

                              final messenger = ScaffoldMessenger.of(context);
                              final success = await widget.auth.updateProfile(
                                firstName: _firstNameController.text.trim(),
                                lastName: _lastNameController.text.trim(),
                                email: _emailController.text.trim(),
                              );

                              if (success) {
                                _isEditingNotifier.value = false;
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      widget.auth.successMessage ?? 'Profile updated!',
                                    ),
                                    backgroundColor: AppTheme.emeraldGreen,
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('Save Changes'),
                    ),
                  ),
                ] else ...[
                  InfoRow(
                    icon: Icons.account_circle_outlined,
                    label: 'Username',
                    value: widget.profile.username,
                  ),
                  InfoRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: widget.profile.email?.isNotEmpty == true
                        ? widget.profile.email!
                        : 'Not set',
                  ),
                  InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'First Name',
                    value: widget.profile.firstName?.isNotEmpty == true
                        ? widget.profile.firstName!
                        : 'Not set',
                  ),
                  InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Last Name',
                    value: widget.profile.lastName?.isNotEmpty == true
                        ? widget.profile.lastName!
                        : 'Not set',
                  ),
                  InfoRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Date Joined',
                    value: formatDateTime(widget.profile.dateJoined),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
