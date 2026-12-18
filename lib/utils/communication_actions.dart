import 'package:flutter/material.dart';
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
