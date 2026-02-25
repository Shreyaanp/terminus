import 'package:flutter/material.dart';

/// Centralized color tokens for the Terminus app.
/// All screens should reference these instead of inline hex colors.
class AppColors {
  AppColors._();

  // ── Background layers ──────────────────────────────────────────────────────
  static const background = Color(0xFF0D1117);
  static const surface = Color(0xFF161B22);
  static const surfaceAlt = Color(0xFF21262D);
  static const border = Color(0xFF30363D);

  // ── Primary palette ────────────────────────────────────────────────────────
  static const primary = Color(0xFF58A6FF);
  static const primaryGreen = Color(0xFF3FB950);
  static const buttonGreen = Color(0xFF238636);

  // ── Semantic ───────────────────────────────────────────────────────────────
  static const error = Color(0xFFF85149);
  static const warning = Color(0xFFF0A500);

  // ── Host type accents ──────────────────────────────────────────────────────
  static const sshIcon = Color(0xFF3FB950);
  static const sshIconBg = Color(0xFF0D3B2E);
  static const vncIcon = Color(0xFFD2A8FF);
  static const vncIconBg = Color(0xFF3D1A6E);

  // ── Text ───────────────────────────────────────────────────────────────────
  static const textPrimary = Colors.white;
  static const textSecondary = Colors.white70;
  static const textTertiary = Colors.white54;
  static const textMuted = Colors.white38;
  static const textDisabled = Colors.white24;
}
