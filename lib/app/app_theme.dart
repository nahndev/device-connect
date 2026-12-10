import 'package:flutter/material.dart';

import '../shared/theme/status_colors.dart';

ThemeData buildAppTheme() => ThemeData(
  colorSchemeSeed: const Color(0xFF0F6298),
  visualDensity: VisualDensity.compact,
  extensions: const [
    StatusColors(
      success: Color(0xFF2EA043),
      warning: Color(0xFFE67E22),
      danger: Color(0xFFD73A49),
      neutral: Color(0xFF6E7781),
    ),
  ],
);
