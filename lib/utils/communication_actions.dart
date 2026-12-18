import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/family_member.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

Future<void> callPhoneNumber(
  BuildContext context, {
  required String name,
  required String phoneNumber,
}) async {
  final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
  if (cleaned.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No phone number saved for $name yet.')),
    );
    return;
  }

  final uri = Uri(scheme: 'tel', path: cleaned);
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open dialer for $phoneNumber.')),
    );
  }
}

Future<void> openWhatsApp(
  BuildContext context, {
  String? phoneNumber,
  String? message,
}) async {
  final digitsOnly =
      (phoneNumber ?? '').replaceAll(RegExp(r'[^\d]'), '');
  final query = (message != null && message.trim().isNotEmpty)
      ? {'text': message.trim()}
      : null;

  final uri = Uri.https(
    'wa.me',
    digitsOnly.isNotEmpty ? '/$digitsOnly' : '/',
    query,
  );

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open WhatsApp. Make sure WhatsApp is installed.'),
      ),
    );
  }
}

Future<void> openInstagram(
  BuildContext context, {
  required String name,
  required String handleOrUrl,
}) async {
  final raw = handleOrUrl.trim();
  if (raw.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No Instagram handle saved for $name yet.')),
    );
    return;
  }

  Uri? uri;
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    uri = Uri.tryParse(raw);
  } else {
    final username = raw.replaceFirst(RegExp(r'^@+'), '').trim();
    if (username.isNotEmpty) {
      uri = Uri.https('www.instagram.com', '/$username/');
    }
  }

  if (uri == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invalid Instagram username or link.')),
    );
    return;
  }

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open Instagram for $raw.')),
    );
  }
}

Future<void> showWhatsAppBirthdayDialog(
  BuildContext context, {
  required String displayName,
  FamilyMember? member,
}) async {
  final appState = AppState();
  final latestPhoto = member != null
      ? (appState.photosForMember(member.id).isNotEmpty
          ? appState.photosForMember(member.id).first.url
          : (member.photos.isNotEmpty ? member.photos.first : null))
      : null;

  final buffer = StringBuffer()
    ..writeln(
      'Happy Birthday $displayName! Wishing you endless blessings, laughter, and happiness from the Family Crew!',
    );
  if (member != null && member.googlePhotosAlbumUrl.trim().isNotEmpty) {
    buffer.writeln('\nMemories Album: ${member.googlePhotosAlbumUrl.trim()}');
  } else if (latestPhoto != null && latestPhoto.isNotEmpty) {
    buffer.writeln('\nLatest Photo: $latestPhoto');
  }

  final message = buffer.toString().trim();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.accentGreen),
          SizedBox(width: 8),
          Expanded(child: Text('WhatsApp Greeting')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ready to send for $displayName:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE7FCE8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.accentGreen.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: Color(0xFF1B5E20)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        if (member != null && member.phoneNumber.trim().isNotEmpty)
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openWhatsApp(
                context,
                phoneNumber: member.phoneNumber,
                message: message,
              );
            },
            child: Text('Message ${member.fullName.split(' ').first}'),
          ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.pop(ctx);
            openWhatsApp(context, message: message);
          },
          icon: const Icon(Icons.send_rounded, size: 18),
          label: const Text('Send to Group'),
        ),
      ],
    ),
  );
}

Future<void> showGiveMemberAccessDialog(
  BuildContext context,
  FamilyMember member,
) async {
  final familyCode = AppState().currentUser?.familyCode ?? '';
  final dobText =
      '${member.dateOfBirth.day}/${member.dateOfBirth.month}/${member.dateOfBirth.year}';
  final inviteText = StringBuffer()
    ..writeln('Hi ${member.fullName}! Join our Family Crew app.')
    ..writeln('Sign up once using these exact details:')
    ..writeln('Name: ${member.fullName}')
    ..writeln('Date of Birth: $dobText');
  if (familyCode.isNotEmpty) {
    inviteText.writeln('Family Code: $familyCode');
  }
  final message = inviteText.toString().trim();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.vpn_key_outlined, color: AppTheme.primaryPurple),
          SizedBox(width: 8),
          Expanded(child: Text('Give App Access')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Share these sign-up details with ${member.fullName} so they get access to the family crew:',
            style: const TextStyle(fontSize: 13, color: AppTheme.textGray),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softLavender,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Name: ${member.fullName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Date of Birth: $dobText',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                if (familyCode.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Family Code: $familyCode',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: message));
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Access details copied!')),
              );
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy'),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.pop(ctx);
            openWhatsApp(
              context,
              phoneNumber: member.phoneNumber,
              message: message,
            );
          },
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
          label: const Text('Send WhatsApp'),
        ),
      ],
    ),
  );
}
