import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app_colours.dart';
import '../app_logo.dart';

/// Shared header copied from Bryanna's Lovable screenshots:
/// APRIL FARM serif wordmark, orange eyebrow, big title, soft subtitle.
/// No Customer/Admin switcher — role comes from login.
class YardHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  const YardHeader({super.key, required this.eyebrow, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const AppLogo(size: 38),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('APRIL FARM', style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 20, letterSpacing: 2.5, fontWeight: FontWeight.w600)),
          const Text('YOUR YARD. YOUR HAPPY PLACE.', style: TextStyle(color: AppColors.textSecondary, fontSize: 8, letterSpacing: 1.8)),
        ]),
      ]),
      const SizedBox(height: 26),
      Text(eyebrow, style: const TextStyle(color: AppColors.orangeSoft, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
      const SizedBox(height: 6),
      Text(title, style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 34, fontWeight: FontWeight.w600, height: 1.05)),
      const SizedBox(height: 6),
      Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
    ]);
  }
}

class YardSearch extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const YardSearch({super.key, required this.hint, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.cream),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.cardSurface,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.orangeSoft)),
      ),
    );
  }
}

class YardPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const YardPrimaryButton({super.key, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, child: ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.orangeSoft, foregroundColor: const Color(0xFF2B1A0E), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      onPressed: onPressed,
      child: Row(children: [Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))), const Icon(Icons.add)]),
    ));
  }
}
