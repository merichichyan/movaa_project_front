import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum SocialPlatform {
  instagram,
  facebook,
  tiktok,
  telegram,
  whatsapp,
  viber,
  youtube,
  linkedin,
  x,
  website,
}

class SocialHelper {
  static SocialPlatform parsePlatform(String? value) {
    if (value == null || value.trim().isEmpty) return SocialPlatform.website;
    final lower = value.trim().toLowerCase();
    switch (lower) {
      case 'instagram':
        return SocialPlatform.instagram;
      case 'facebook':
        return SocialPlatform.facebook;
      case 'tiktok':
        return SocialPlatform.tiktok;
      case 'telegram':
        return SocialPlatform.telegram;
      case 'whatsapp':
        return SocialPlatform.whatsapp;
      case 'viber':
        return SocialPlatform.viber;
      case 'youtube':
        return SocialPlatform.youtube;
      case 'linkedin':
        return SocialPlatform.linkedin;
      case 'x':
      case 'twitter':
        return SocialPlatform.x;
      default:
        return SocialPlatform.website;
    }
  }

  static String platformToString(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return 'Instagram';
      case SocialPlatform.facebook:
        return 'Facebook';
      case SocialPlatform.tiktok:
        return 'TikTok';
      case SocialPlatform.telegram:
        return 'Telegram';
      case SocialPlatform.whatsapp:
        return 'WhatsApp';
      case SocialPlatform.viber:
        return 'Viber';
      case SocialPlatform.youtube:
        return 'YouTube';
      case SocialPlatform.linkedin:
        return 'LinkedIn';
      case SocialPlatform.x:
        return 'X';
      case SocialPlatform.website:
        return 'Website';
    }
  }

  static SocialPlatform detectPlatform(String url) {
    if (url.trim().isEmpty) return SocialPlatform.website;

    final lower = url.trim().toLowerCase();
    Uri? uri = Uri.tryParse(lower.contains('://') ? lower : 'https://$lower');
    final host = uri?.host.toLowerCase() ?? lower;

    if (host.contains('instagram.com') || host.contains('instagr.am')) {
      return SocialPlatform.instagram;
    }
    if (host.contains('facebook.com') || host.contains('fb.com') || host.contains('fb.me')) {
      return SocialPlatform.facebook;
    }
    if (host.contains('tiktok.com')) {
      return SocialPlatform.tiktok;
    }
    if (host == 't.me' || host.endsWith('.t.me') || host.contains('telegram.me') || host.contains('telegram.org')) {
      return SocialPlatform.telegram;
    }
    if (host == 'wa.me' || host.endsWith('.wa.me') || host.contains('whatsapp.com')) {
      return SocialPlatform.whatsapp;
    }
    if (host.contains('viber.com') || host.contains('viber.me')) {
      return SocialPlatform.viber;
    }
    if (host.contains('youtube.com') || host.contains('youtu.be')) {
      return SocialPlatform.youtube;
    }
    if (host.contains('linkedin.com')) {
      return SocialPlatform.linkedin;
    }
    if (host.contains('twitter.com') || host == 'x.com' || host.endsWith('.x.com')) {
      return SocialPlatform.x;
    }

    return SocialPlatform.website;
  }

  static String normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('file:') ||
        lower.startsWith('vbscript:')) {
      throw const FormatException('Անվավեր կամ վտանգավոր URL format');
    }

    String formatted = trimmed;
    if (!formatted.startsWith('http://') && !formatted.startsWith('https://')) {
      formatted = 'https://$formatted';
    }

    final uri = Uri.tryParse(formatted);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      throw const FormatException('Անվավեր URL format');
    }

    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw const FormatException('Միայն HTTP և HTTPS URL-ներն են թույլատրված');
    }

    return uri.toString();
  }

  static String getDisplayName(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return 'Instagram';
      case SocialPlatform.facebook:
        return 'Facebook';
      case SocialPlatform.tiktok:
        return 'TikTok';
      case SocialPlatform.telegram:
        return 'Telegram';
      case SocialPlatform.whatsapp:
        return 'WhatsApp';
      case SocialPlatform.viber:
        return 'Viber';
      case SocialPlatform.youtube:
        return 'YouTube';
      case SocialPlatform.linkedin:
        return 'LinkedIn';
      case SocialPlatform.x:
        return 'X (Twitter)';
      case SocialPlatform.website:
        return 'Վեբ-կայք';
    }
  }

  static Color getBrandColor(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return const Color(0xFFE1306C);
      case SocialPlatform.facebook:
        return const Color(0xFF1877F2);
      case SocialPlatform.tiktok:
        return const Color(0xFF000000);
      case SocialPlatform.telegram:
        return const Color(0xFF29A9EA);
      case SocialPlatform.whatsapp:
        return const Color(0xFF25D366);
      case SocialPlatform.viber:
        return const Color(0xFF7360F2);
      case SocialPlatform.youtube:
        return const Color(0xFFFF0000);
      case SocialPlatform.linkedin:
        return const Color(0xFF0077B5);
      case SocialPlatform.x:
        return const Color(0xFF14171A);
      case SocialPlatform.website:
        return const Color(0xFF6C5CE7);
    }
  }

  static IconData getIconData(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return Icons.camera_alt_rounded;
      case SocialPlatform.facebook:
        return Icons.facebook_rounded;
      case SocialPlatform.tiktok:
        return Icons.music_note_rounded;
      case SocialPlatform.telegram:
        return Icons.send_rounded;
      case SocialPlatform.whatsapp:
        return Icons.chat_bubble_rounded;
      case SocialPlatform.viber:
        return Icons.phone_in_talk_rounded;
      case SocialPlatform.youtube:
        return Icons.play_arrow_rounded;
      case SocialPlatform.linkedin:
        return Icons.work_rounded;
      case SocialPlatform.x:
        return Icons.close_rounded;
      case SocialPlatform.website:
        return Icons.language_rounded;
    }
  }

  static Future<bool> launchSocialUrl(String url) async {
    try {
      final normalized = normalizeUrl(url);
      final uri = Uri.parse(normalized);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
