import 'package:flutter/material.dart';
import '../../app_colours.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Terms of Service',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Section(
                title: '1. About this app',
                body:
                    'April Farm is a booking and livery management app for April Farm equestrian centre in Headley, Newbury. It lets riders book arena hire, clinics and events, manage their horses and livery, and receive updates from the yard.',
              ),
              _Section(
                title: '2. Your account',
                body:
                    'You need an account to make bookings. You are responsible for keeping your password safe and for anything done using your account. If you think someone else has used your account, contact April Farm straight away.',
              ),
              _Section(
                title: '3. Bookings and cancellations',
                body:
                    'A booking is confirmed once it appears in My Bookings. You can cancel a booking from My Bookings. Please cancel at least 24 hours before the start time where possible so the slot can be offered to someone else.',
              ),
              _Section(
                title: '4. Payments',
                body:
                    'Payments for bookings and livery are handled by April Farm. Card details saved in the app are stored only as the last four digits, card brand and expiry date. No full card numbers are stored in the app.',
              ),
              _Section(
                title: '5. Using the app fairly',
                body:
                    'Do not use the app to abuse, harass or mislead other users or staff, or to try to access accounts or data that are not yours.',
              ),
              _Section(
                title: '6. Changes to these terms',
                body:
                    'April Farm may update these terms from time to time. The latest version will always be shown in the app.',
              ),
              _Section(
                title: '7. Contact',
                body:
                    'Questions about these terms? Email admin@aprilfarm.com or call April Farm on 07989 436059.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String body;

  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}