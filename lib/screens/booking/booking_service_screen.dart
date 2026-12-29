import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_colours.dart';
import '../messages/messages_screen.dart';
import 'events_screen.dart';

/// Book a Session with Sharon. There are no private lessons to
/// instant-book: arena hire is arranged by messaging Sharon, and
/// clinics/Youngstars are events with tickets.
class BookingServiceScreen extends StatelessWidget {
  const BookingServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.orangeSoft),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Book a Session with Sharon',
            style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 21, fontWeight: FontWeight.w600)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card(context,
            title: 'Arena Hire',
            subtitle: '50m x 60m sand/fibre arena at Headley. Contact Sharon for more information.',
            price: 'Contact April Farm',
            icon: Icons.stadium_outlined,
            color: AppColors.statusGreen,
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const MessagesScreen(
                prefill: 'Hi Sharon, I would like to hire the arena. Please could you tell me about availability and prices?',
                enquiryType: 'arena_hire',
              ),
            )),
          ),
          const SizedBox(height: 12),
          _card(context,
            title: 'Events & Clinics',
            subtitle: 'Clinics, Youngstars and special events at April Farm.',
            price: 'Buy tickets per event',
            icon: Icons.event_outlined,
            color: AppColors.sky,
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const EventTypesScreen(),
            )),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, {required String title, required String subtitle, required String price, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.cardSurface, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
        child: Row(children: [
          Container(width: 54, height: 54, decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle), child: Icon(icon, color: color, size: 26)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.35)),
            const SizedBox(height: 8),
            Text(price, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
          ])),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ]),
      ),
    );
  }
}
