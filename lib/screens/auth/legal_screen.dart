import 'package:flutter/material.dart';
import '../../app_colours.dart';

enum LegalKind { terms, privacy }

/// Shows the Terms & Conditions or the Privacy Policy.
///
/// IMPORTANT: this wording is a DRAFT placeholder. April Farm must review
/// and approve the final text before the app is launched.
class LegalScreen extends StatelessWidget {
  final LegalKind kind;

  const LegalScreen({super.key, required this.kind});

  static const List<List<String>> _terms = [
    [
      'Using the app',
      'April Farm lets you book arena hire, lessons, clinics and events. '
          'Please give accurate details when you register and when you book.',
    ],
    [
      'Bookings',
      'A booking is confirmed when you see the confirmation screen. '
          'Availability is set by April Farm.',
    ],
    [
      'Cancellations',
      'You can cancel a booking from My Bookings. Any notice period or '
          'fees will be set by April Farm. [To be confirmed]',
    ],
    [
      'Payments',
      'Online payment is not available in this version of the app. '
          '[To be confirmed]',
    ],
    [
      'Safety',
      'Horse riding carries risks. Please follow the instructions of April '
          'Farm staff and wear suitable safety equipment. '
          '[Final wording to be confirmed by April Farm]',
    ],
  ];

  static const List<List<String>> _privacy = [
    [
      'What we collect',
      'When you register we ask for your name, email address, telephone '
          'number and date of birth. We also keep a record of your bookings.',
    ],
    [
      'Why we collect it',
      'To create your account, manage your bookings and contact you about '
          'them.',
    ],
    [
      'Where it is stored',
      'Your details are stored in the database that powers the app.',
    ],
    [
      'Your rights',
      'You can ask April Farm to show you, correct or delete your '
          'information. [Contact details to be confirmed]',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final isTerms = kind == LegalKind.terms;
    final title = isTerms ? 'Terms & Conditions' : 'Privacy Policy';
    final sections = isTerms ? _terms : _privacy;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primaryOrange.withValues(alpha: 0.4),
              ),
            ),
            child: const Text(
              'Draft: the final wording will be approved by April Farm before launch.',
              style: TextStyle(
                color: AppColors.primaryOrange,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
          for (final section in sections) ...[
            Text(
              section[0],
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              section[1],
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
