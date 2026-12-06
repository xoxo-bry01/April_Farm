import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app_colours.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  Future<void> _emailAdmin(BuildContext context) async {
    // TESTING: emails go to Bryanna's admin account for now.
    // Switch to 'admin@aprilfarm.com' (Sharon) when this is live.
    const adminEmail = 'sonebongbryannandone@gmail.com';
    final uri = Uri(
      scheme: 'mailto',
      path: adminEmail,
      query: 'subject=April Farm app help',
    );
    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not open your email app. '
                'Email $adminEmail for help.')),
      );
    }
  }

  Future<void> _callAdmin(BuildContext context) async {
    // TESTING: calls go to Bryanna's number for now, not Sharon's.
    // Switch to '07989436059' (April Farm) when this is live.
    const adminPhone = '07801149960';
    final uri = Uri(scheme: 'tel', path: adminPhone);
    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not open the phone app. '
                'Call $adminPhone.')),
      );
    }
  }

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
          'Help & Support',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Contact Admin Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.headset_mic_outlined,
                        color: AppColors.primaryOrange,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Need Direct Help?',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Contact the April Farm admin office directly.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _emailAdmin(context),
                      icon: const Icon(Icons.email_outlined,
                          color: Colors.white),
                      label: const Text(
                        'Email Admin',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(
                            color: AppColors.primaryOrange),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _callAdmin(context),
                      icon: const Icon(Icons.phone_outlined,
                          color: AppColors.primaryOrange),
                      label: const Text(
                        'Call Admin',
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              const Text(
                'Frequently Asked Questions',
                style: TextStyle(
                  color: AppColors.primaryOrange,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              _buildFaqTile(
                question: 'How do I cancel or reschedule an arena booking?',
                answer:
                    'Navigate to "My Bookings" from the home dashboard, select the active booking, and tap "Cancel Booking". For rescheduling, please adjust your slot before 24 hours of the start time.',
              ),
              _buildFaqTile(
                question: 'What are the arena opening hours?',
                answer:
                    'Indoor and Outdoor Arenas are open daily from 06:00 AM to 09:00 PM. Floodlights turn on automatically during evening bookings.',
              ),
              _buildFaqTile(
                question: 'How do I add a new horse to my livery account?',
                answer:
                    'Go to Profile > My Horses and tap the "+" icon in the top right corner to submit details for approval by yard management.',
              ),
              _buildFaqTile(
                question: 'When are monthly livery invoices issued?',
                answer:
                    'Invoices are generated on the 1st of every month and sent directly to your registered email address.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqTile({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        iconColor: AppColors.primaryOrange,
        collapsedIconColor: AppColors.textSecondary,
        title: Text(
          question,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}