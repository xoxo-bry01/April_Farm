import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app_colours.dart';
import 'arena_diary_monthly_view.dart';

/// Admin Schedule: Arena diary, matching Bryanna's design.
/// No Customer/Admin switcher.
class ArenaDiaryScreen extends StatelessWidget {
  const ArenaDiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('A WELL-KEPT YARD',
                      style: TextStyle(color: AppColors.orangeSoft, fontSize: 11, letterSpacing: 2.2, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('Arena diary',
                      style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 34, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('A little organisation. A lot more saddle time.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
            const Expanded(child: ArenaDiaryMonthlyView()),
          ],
        ),
      ),
    );
  }
}
