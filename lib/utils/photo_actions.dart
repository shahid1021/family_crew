import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/family_member.dart';
import '../models/photo_item.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

Future<void> openGooglePhotosAlbum(BuildContext context, String rawUrl) async {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No Google Photos album link added for this member yet.'),
      ),
    );
    return;
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invalid Google Photos link.')),
    );
    return;
  }

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open Google Photos or browser for this link.'),
      ),
    );
  }
}

Future<void> pickAndUploadMemberPhotos(
  BuildContext context, {
  required FamilyMember member,
  String caption = '',
}) async {
  final files = await FilePicker.pickFiles(
    dialogTitle: 'Select photos for ${member.fullName}',
    type: FileType.image,
  );
  if (files.isEmpty || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        'Uploading ${files.length} photo(s) for ${member.fullName}...',
      ),
    ),
  );

  int uploadedCount = 0;
  try {
    for (final file in files) {
      final bytes = await file.readAsBytes();
      await AppState().uploadPhotoAndSync(
        memberId: member.id,
        bytes: bytes,
        fileName: file.name,
        caption: caption.isNotEmpty
            ? caption
            : '${member.fullName.split(' ').first} Memory',
      );
      uploadedCount++;
    }
    if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Saved $uploadedCount photo(s) for ${member.fullName}!',
          ),
        ),
      );
    }
  } catch (error) {
    if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text('Photo upload failed: $error')),
      );
    }
  }
}

Future<void> showEditGooglePhotosLinkDialog(
  BuildContext context,
  FamilyMember member,
) async {
  final controller = TextEditingController(text: member.googlePhotosAlbumUrl);
  bool saving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('${member.fullName.split(' ').first}\'s Google Photos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste the shared album link from Google Photos (e.g. https://photos.app.goo.gl/...).',
              style: TextStyle(fontSize: 12, color: AppTheme.textGray),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Google Photos Album URL',
                hintText: 'https://photos.app.goo.gl/...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: saving
                ? null
                : () async {
                    setDialogState(() => saving = true);
                    try {
                      await AppState().updateMemberAndSync(
                        member.copyWith(
                          googlePhotosAlbumUrl: controller.text.trim(),
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Updated Google Photos album for ${member.fullName}',
                            ),
                          ),
                        );
                      }
                    } catch (error) {
                      if (ctx.mounted) {
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Save failed: $error')),
                        );
                      }
                    }
                  },
            child: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save Link'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}

Future<void> showAdminPinDialog(BuildContext context) async {
  final appState = AppState();
  if (appState.isAdmin) {
    final pinController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Admin Mode Active'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You can upload local photos, link Google Photos albums, and delete photos.',
              style: TextStyle(fontSize: 13, color: AppTheme.textGray),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'New Admin PIN (optional, min 4 digits)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await appState.lockAdmin();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Lock Admin'),
          ),
          ElevatedButton(
            onPressed: () async {
              final nextPin = pinController.text.trim();
              if (nextPin.isNotEmpty) {
                if (nextPin.length < 4) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('PIN must be at least 4 digits')),
                  );
                  return;
                }
                await appState.updateAdminPin(nextPin);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
    pinController.dispose();
    return;
  }

  final pinController = TextEditingController();
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Unlock Admin Mode'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appState.isUsingDefaultPin
                  ? 'Enter your Admin PIN to add/manage photos for every family member (default PIN: 1234).'
                  : 'Enter your Admin PIN to add/manage photos.',
              style: const TextStyle(fontSize: 13, color: AppTheme.textGray),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Admin PIN',
                errorText: errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await appState.unlockAdmin(pinController.text);
              if (ok) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Admin Mode unlocked!')),
                  );
                }
              } else {
                setDialogState(() => errorText = 'Incorrect PIN');
              }
            },
            child: const Text('Unlock'),
          ),
        ],
      ),
    ),
  );
  pinController.dispose();
}

void showFullscreenPhotoDialog(
  BuildContext context,
  PhotoItem photo,
  String ownerName,
) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(ownerName, style: const TextStyle(color: Colors.white)),
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(ctx),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.65,
            ),
            child: InteractiveViewer(
              child: Image.network(
                photo.url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white70,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          if (photo.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                photo.caption,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
        ],
      ),
    ),
  );
}
