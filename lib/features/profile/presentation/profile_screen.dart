import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/route_names.dart';
import '../../../core/services/photo_storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../auth/domain/user_model.dart';
import '../../auth/presentation/auth_provider.dart';

/// Account hub: identity, search preferences, and session actions.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  static final NumberFormat _peso = NumberFormat.decimalPattern();

  String _budgetLabel(RenterPreferences preferences) {
    return '₱${_peso.format(preferences.budgetMin)} – '
        '₱${_peso.format(preferences.budgetMax)} / month';
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenameDialog(initialName: currentName),
    );
    if (result == null) return;

    final name = result.trim();
    if (name.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A display name cannot be empty.')),
      );
      return;
    }

    final saved =
        await ref.read(authStateProvider.notifier).updateDisplayName(name);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Name updated.'
              : 'Could not update your name. Check your connection and try '
                  'again.',
        ),
      ),
    );
  }

  Future<void> _editPreferences(BuildContext context) async {
    final saved = await Navigator.of(context)
        .pushNamed<bool>(AppRoutes.preferencesEditor);
    if (!context.mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Preferences updated.')),
    );
  }

  Future<void> _editPhoto(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  key: const Key('profile_photo_choose'),
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(sheetContext, 'choose'),
                ),
                if (user.photoUrl.isNotEmpty)
                  ListTile(
                    key: const Key('profile_photo_remove'),
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Remove photo'),
                    onTap: () => Navigator.pop(sheetContext, 'remove'),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;

    final notifier = ref.read(authStateProvider.notifier);

    if (action == 'remove') {
      final error = await notifier.removeProfilePhoto();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Profile photo removed.')),
      );
      return;
    }

    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 900,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the photo picker: $error')),
      );
      return;
    }
    if (picked == null || !context.mounted) return;

    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    if (bytes.lengthInBytes > PhotoStorageService.maxBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That photo is larger than 5 MB.')),
      );
      return;
    }

    final error = await notifier.updateProfilePhoto(
      bytes: bytes,
      fileName: picked.name,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Profile photo updated.')),
    );
  }

  Future<void> _sendVerificationEmail(
    BuildContext context,
    WidgetRef ref,
    String email,
  ) async {
    final notifier = ref.read(authStateProvider.notifier);
    final sent = await notifier.resendVerificationEmail();
    if (!context.mounted) return;

    final message = sent
        ? 'Verification link sent to $email. Open it, then tap Refresh.'
        : (ref.read(authStateProvider).errorMessage ??
            'Could not send the verification link.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: sent
            ? SnackBarAction(
                label: 'Refresh',
                onPressed: notifier.refreshVerification,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    final preferences = user?.preferences;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: AmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const TabHeader(
                kicker: 'Account',
                title: 'Profile',
                titleSize: 26,
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    GlassSurface(
                      borderRadius: BorderRadius.circular(28),
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          _ProfileAvatar(
                            user: user,
                            onTap: user == null
                                ? null
                                : () => _editPhoto(context, ref),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        user?.displayName ?? 'Swipeinn user',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.navyDark,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    InkWell(
                                      key: const Key('profile_edit_name'),
                                      onTap: user == null
                                          ? null
                                          : () => _editName(
                                                context,
                                                ref,
                                                user.displayName,
                                              ),
                                      borderRadius: BorderRadius.circular(999),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.edit_outlined,
                                          size: 15,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  user?.email ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                if (user?.isOwnerVerified == true) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.verifiedBlue
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      '✓ Verified owner',
                                      style: TextStyle(
                                        color: AppTheme.verifiedBlue,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassSurface(
                      borderRadius: BorderRadius.circular(28),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'SAVED PREFERENCES',
                                  style: TextStyle(
                                    color: AppTheme.navyDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              if (preferences != null)
                                const Text(
                                  'Active',
                                  style: TextStyle(
                                    color: AppTheme.sageDeep,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              TextButton(
                                key: const Key('profile_edit_prefs'),
                                onPressed: user == null
                                    ? null
                                    : () => _editPreferences(context),
                                style: TextButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: const Size(0, 30),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: AppTheme.sageDeep,
                                ),
                                child: const Text('Edit'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (preferences == null)
                            const Text(
                              'Not set yet.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            )
                          else ...[
                            _PrefRow(
                              label: 'Preferred Type',
                              value: preferences.propertyTypes
                                  .map((type) => type.label)
                                  .join(', '),
                            ),
                            _PrefRow(
                              label: 'Target Budget',
                              value: _budgetLabel(preferences),
                            ),
                            _PrefRow(
                              label: 'Preferred Areas',
                              value: preferences.areas.isEmpty
                                  ? 'Anywhere'
                                  : preferences.areas.join(', '),
                            ),
                            _PrefRow(
                              label: 'Move-in Window',
                              value: preferences.moveInWindow.label,
                              last: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassSurface(
                      borderRadius: BorderRadius.circular(28),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Email',
                                      style: TextStyle(
                                        color: AppTheme.navyDark,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Sign-in address',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _EmailVerificationStatus(
                                verified: ref
                                    .watch(authStateProvider)
                                    .isEmailVerified,
                                onVerify: user == null
                                    ? null
                                    : () => _sendVerificationEmail(
                                          context,
                                          ref,
                                          user.email,
                                        ),
                              ),
                            ],
                          ),
                          if ((user?.createdAt ?? 0) > 0) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.only(top: 10),
                              decoration: const BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Color(0x33CBD5E1)),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined,
                                      size: 15, color: AppTheme.textSecondary),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Member since',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    DateFormat.yMMMMd().format(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        user!.createdAt,
                                      ),
                                    ),
                                    style: const TextStyle(
                                      color: AppTheme.navyDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(authStateProvider.notifier).signOut(),
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('Sign Out'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.passRed,
                          side: BorderSide(
                            color: AppTheme.passRed.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ),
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

class _PrefRow extends StatelessWidget {
  final String label;
  final String value;
  final bool last;

  const _PrefRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x33CBD5E1))),
            ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppTheme.navyDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sage avatar with the camera affordance that opens the photo sheet.
class _ProfileAvatar extends StatelessWidget {
  final UserModel? user;
  final VoidCallback? onTap;

  const _ProfileAvatar({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final photoUrl = user?.photoUrl ?? '';
    final initial = user?.displayName.isNotEmpty == true
        ? user!.displayName[0].toUpperCase()
        : 'S';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 64,
            height: 64,
            child: photoUrl.isEmpty
                ? _SageInitial(initial: initial)
                : Image.network(
                    photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _SageInitial(initial: initial),
                  ),
          ),
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: Material(
            color: AppTheme.navyDark,
            shape: const CircleBorder(),
            child: InkWell(
              key: const Key('profile_photo_button'),
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.photo_camera_outlined,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SageInitial extends StatelessWidget {
  final String initial;

  const _SageInitial({required this.initial});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE0A3D9C9), Color(0xD67BBDAA)],
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// "Verified" badge, or the button that sends the confirmation link.
class _EmailVerificationStatus extends StatelessWidget {
  final bool verified;
  final VoidCallback? onVerify;

  const _EmailVerificationStatus({
    required this.verified,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    if (verified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.sageLight.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 14, color: AppTheme.sageDeep),
            SizedBox(width: 4),
            Text(
              'Verified',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.sageDeep,
              ),
            ),
          ],
        ),
      );
    }

    return TextButton(
      key: const Key('profile_verify_email'),
      onPressed: onVerify,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 30),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: const Text('Verify'),
    );
  }
}

/// Owns the name field's controller so it outlives the dialog's exit
/// animation. Disposing it as soon as `showDialog` returns throws while the
/// route is still fading out.
class _RenameDialog extends StatefulWidget {
  final String initialName;

  const _RenameDialog({required this.initialName});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Display name'),
      content: TextField(
        key: const Key('profile_name_field'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('profile_name_save'),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
