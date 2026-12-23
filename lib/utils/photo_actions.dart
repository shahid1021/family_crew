import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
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
  final files = await ImagePicker().pickMultiImage(imageQuality: 90);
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
        fileName: file.name.isNotEmpty ? file.name : 'photo.jpg',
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
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _EditAlbumLinkDialog(member: member),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Updated Google Photos album for ${member.fullName}'),
      ),
    );
  }
}

class _EditAlbumLinkDialog extends StatefulWidget {
  final FamilyMember member;
  const _EditAlbumLinkDialog({required this.member});

  @override
  State<_EditAlbumLinkDialog> createState() => _EditAlbumLinkDialogState();
}

class _EditAlbumLinkDialogState extends State<_EditAlbumLinkDialog> {
  late final TextEditingController _controller;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.member.googlePhotosAlbumUrl,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await AppState().updateMemberAndSync(
        widget.member.copyWith(googlePhotosAlbumUrl: _controller.text.trim()),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = 'Save failed: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.member.fullName.split(' ').first;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('$firstName\'s Google Photos'),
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
            controller: _controller,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Google Photos Album URL',
              hintText: 'https://photos.app.goo.gl/...',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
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
    );
  }
}

Future<void> showAdminPinDialog(BuildContext context) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => const _AdminPinDialog(),
  );
  if (!context.mounted || result == null) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(result)),
  );
}

class _AdminPinDialog extends StatefulWidget {
  const _AdminPinDialog();

  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final TextEditingController _pinController = TextEditingController();
  late final bool _startedAsAdmin;
  String? _errorText;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _startedAsAdmin = AppState().isAdmin;
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleLock() async {
    setState(() => _busy = true);
    await AppState().lockAdmin();
    if (mounted) Navigator.pop(context, 'Admin Mode locked');
  }

  Future<void> _handleUpdatePin() async {
    final nextPin = _pinController.text.trim();
    if (nextPin.isEmpty) {
      Navigator.pop(context);
      return;
    }
    if (nextPin.length < 4) {
      setState(() => _errorText = 'PIN must be at least 4 digits');
      return;
    }
    setState(() => _busy = true);
    await AppState().updateAdminPin(nextPin);
    if (mounted) Navigator.pop(context, 'Admin PIN updated!');
  }

  Future<void> _handleUnlock() async {
    setState(() {
      _busy = true;
      _errorText = null;
    });
    final ok = await AppState().unlockAdmin(_pinController.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, 'Admin Mode unlocked!');
    } else {
      setState(() {
        _busy = false;
        _errorText = 'Incorrect PIN';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    if (_startedAsAdmin) {
      return AlertDialog(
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
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'New Admin PIN (optional, min 4 digits)',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : _handleLock,
            child: const Text('Lock Admin'),
          ),
          ElevatedButton(
            onPressed: _busy ? null : _handleUpdatePin,
            child: const Text('Done'),
          ),
        ],
      );
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Unlock Admin Mode'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (appState.isUsingDefaultPin &&
                    appState.currentUser?.isCrewAdmin != false)
                ? 'Enter your Admin PIN to add/manage photos and members (default PIN: 1234).'
                : 'Enter your Admin PIN (ask your Family Admin if you do not have it).',
            style: const TextStyle(fontSize: 13, color: AppTheme.textGray),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 6,
            decoration: InputDecoration(
              labelText: 'Admin PIN',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _busy ? null : _handleUnlock,
          child: const Text('Unlock'),
        ),
      ],
    );
  }
}

Future<void> downloadPhotoToDevice(
  BuildContext context,
  PhotoItem photo,
  String ownerName,
) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    const SnackBar(content: Text('Downloading photo...')),
  );

  try {
    final uri = Uri.parse(photo.url);
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}');
    }

    final ext = uri.path.toLowerCase().endsWith('.webp')
        ? 'webp'
        : (uri.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg');
    final safeName = ownerName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        '${safeName.isEmpty ? 'family_photo' : safeName}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Photo',
      fileName: fileName,
      bytes: response.bodyBytes,
      mimeType: ext == 'webp'
          ? 'image/webp'
          : (ext == 'png' ? 'image/png' : 'image/jpeg'),
    );

    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          savedUri != null ? 'Photo saved ($fileName)!' : 'Save cancelled.',
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text('Download failed: $error')),
    );
  }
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
            actions: [
              IconButton(
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                tooltip: 'Download Photo',
                onPressed: () => downloadPhotoToDevice(ctx, photo, ownerName),
              ),
            ],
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
