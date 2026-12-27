// ignore_for_file: camel_case_types

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:talkie/services/api_config.dart';

class UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final Uint8List? memoryBytes;
  final String initials;
  final double size;
  final Color backgroundColor;
  final Gradient? gradient;
  final bool isAnonymous;
  final double fontSize;
  final Border? border;

  const UserAvatar({
    super.key,
    this.avatarUrl,
    this.memoryBytes,
    required this.initials,
    this.size = 44,
    this.backgroundColor = const Color(0xFF38BDF8),
    this.gradient,
    this.isAnonymous = false,
    this.fontSize = 15,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = !isAnonymous ? ApiConfig.resolveMediaUrl(avatarUrl) : null;

    Widget fallback = Text(
      initials,
      style: GoogleFonts.poppins(
        color: Colors.white,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
      ),
    );

    Widget child;
    if (isAnonymous) {
      child = Icon(
        Icons.theater_comedy_rounded,
        size: size * 0.48,
        color: Colors.white,
      );
    } else if (memoryBytes != null) {
      child = Image.memory(
        memoryBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else if (resolvedUrl != null) {
      child = Image.network(
        resolvedUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(child: fallback),
      );
    } else {
      child = fallback;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isAnonymous ? (gradient ?? const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )) : gradient,
        color: isAnonymous || gradient != null ? null : backgroundColor,
        border: border,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: child,
    );
  }
}
