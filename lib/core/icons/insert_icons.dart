import 'package:flutter/material.dart';

/// Shared icon catalogue for Insert → Icons. Names are stored on the slide
/// element so the canvas renders the exact same glyph that was picked.
const Map<String, IconData> insertIcons = <String, IconData>{
  'Star': Icons.star_rounded,
  'Heart': Icons.favorite_rounded,
  'Check': Icons.check_circle_outline,
  'Arrow': Icons.arrow_forward_rounded,
  'Home': Icons.home_outlined,
  'Person': Icons.person_outline,
  'Briefcase': Icons.work_outline,
  'School': Icons.school_outlined,
  'Phone': Icons.phone_outlined,
  'Email': Icons.email_outlined,
  'Calendar': Icons.calendar_month_outlined,
  'Cloud': Icons.cloud_outlined,
  'Lock': Icons.lock_outline,
  'Lightbulb': Icons.lightbulb_outline,
  'Flag': Icons.flag_outlined,
  'Info': Icons.info_outline,
  'Warning': Icons.warning_amber_outlined,
  'Play': Icons.play_circle_outline,
  'Music': Icons.music_note_outlined,
  'Camera': Icons.photo_camera_outlined,
  'Chat': Icons.chat_bubble_outline,
  'Cart': Icons.shopping_cart_outlined,
  'Globe': Icons.public_outlined,
  'Download': Icons.download_outlined,
};

IconData insertIconFor(String name) => insertIcons[name] ?? Icons.star_rounded;
