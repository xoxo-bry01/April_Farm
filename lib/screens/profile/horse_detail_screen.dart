import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_colours.dart';
import 'edit_horse_screen.dart';

/// Beautiful horse profile, opened by tapping a horse card.
/// Editing lives behind the Edit button, not as the whole page.
class HorseDetailScreen extends StatelessWidget {
  final Map<String, dynamic> horse;

  const HorseDetailScreen({super.key, required this.horse});

  @override
  Widget build(BuildContext context) {
    final imageUrl = (horse['ImageURL'] ?? '').toString();
    final breed = (horse['Breed'] ?? '').toString();
    final height = (horse['Height'] ?? '').toString();
    final age = horse['Age'];
    final notes = (horse['Notes'] ?? '').toString();

    Widget fact(String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.orangeSoft,
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(value.isEmpty ? 'Not added yet' : value,
                  style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: imageUrl.isNotEmpty
                  ? Image.network(imageUrl, fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Image.asset('Assets/Images/arena.jpg',
                              fit: BoxFit.cover))
                  : Image.asset('Assets/Images/arena.jpg', fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Container(color: AppColors.deepGreen)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (breed.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                          color: AppColors.peachTint,
                          borderRadius: BorderRadius.circular(999)),
                      child: Text(breed.toUpperCase(),
                          style: const TextStyle(
                              color: AppColors.amber,
                              fontSize: 10,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700)),
                    ),
                  const SizedBox(height: 12),
                  Text((horse['Name'] ?? 'Horse').toString(),
                      style: GoogleFonts.fraunces(
                          color: AppColors.cream,
                          fontSize: 40,
                          fontWeight: FontWeight.w600)),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('“$notes”',
                        style: GoogleFonts.fraunces(
                            color: AppColors.textSecondary,
                            fontSize: 17,
                            fontStyle: FontStyle.italic)),
                  ],
                  const SizedBox(height: 22),
                  Row(children: [
                    fact('Breed', breed),
                    const SizedBox(width: 12),
                    fact('Age', age == null ? '' : '$age years'),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    fact('Height', height.isEmpty ? '' : '$height hh'),
                    const SizedBox(width: 12),
                    fact('Yard', 'April Farm, Headley'),
                  ]),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final changed = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => EditHorseScreen(horse: horse)),
                        );
                        if (changed == true && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit horse'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.cream,
                        side: BorderSide(
                            color:
                                AppColors.orangeSoft.withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
