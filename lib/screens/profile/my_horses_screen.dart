import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';
import 'add_horse_screen.dart';
import 'edit_horse_screen.dart';
import '../livery/my_livery_screen.dart';
import '../../app_logo.dart';

class _HorseAvatar extends StatelessWidget {
  final String imageUrl;

  const _HorseAvatar({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primaryOrange.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.pets, color: AppColors.primaryOrange),
      );
    }
    return CircleAvatar(
      radius: 24,
      backgroundImage: NetworkImage(imageUrl),
      backgroundColor: AppColors.primaryOrange.withValues(alpha: 0.15),
    );
  }
}

class MyHorsesScreen extends StatefulWidget {
  const MyHorsesScreen({super.key});

  @override
  State<MyHorsesScreen> createState() => _MyHorsesScreenState();
}

class _MyHorsesScreenState extends State<MyHorsesScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadHorses();
  }

  Future<List<Map<String, dynamic>>> _loadHorses() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];
    final rows = await Supabase.instance.client
        .from('tblHorse')
        .select('HorseID, Name, Breed, Height, Age, Notes, ImageURL')
        .eq('UserID', user.id)
        .order('Name', ascending: true);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  void _refresh() {
    setState(() {
      _future = _loadHorses();
    });
  }

  Future<void> _deleteHorse(Map<String, dynamic> horse) async {
    final name = (horse['Name'] ?? 'this horse').toString();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text('Delete horse?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text('Delete $name? This cannot be undone.',
            style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await Supabase.instance.client
          .from('tblHorse')
          .delete()
          .eq('HorseID', horse['HorseID'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Horse deleted.')),
      );
      _refresh();
    } catch (e) {
      debugPrint('Failed to delete horse: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete: $e')),
      );
    }
  }

  String _details(Map<String, dynamic> horse) {
    final parts = <String>[];
    final height = (horse['Height'] ?? '').toString();
    if (height.isNotEmpty) parts.add('$height hh');
    final breed = (horse['Breed'] ?? '').toString();
    if (breed.isNotEmpty) parts.add(breed);
    final age = horse['Age'];
    if (age != null) parts.add('Age $age');
    return parts.isEmpty ? 'No details yet' : parts.join(' • ');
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
        title: Row(children: [
          const AppLogo(size: 30),
          const SizedBox(width: 10),
          Text('My Horses', style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 22, fontWeight: FontWeight.w600)),
        ]),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('THE BEST PART OF YOUR DAY', style: TextStyle(color: AppColors.orangeSoft, fontSize: 11, letterSpacing: 2.2, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('My horses', style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 32, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Your four-legged favourites, all in one place.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyLiveryScreen())),
              icon: const Icon(Icons.home_outlined, size: 18),
              label: const Text('Horse Livery'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.cream, side: BorderSide(color: AppColors.orangeSoft.withValues(alpha: 0.6)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(vertical: 13)),
            ),
          ),
        ),
        Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load your horses. Please try again.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          final horses = snapshot.data ?? [];
          if (horses.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No horses yet.\nTap + to add your first one.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: horses
                .map((horse) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildHorseCard(horse),
                    ))
                .toList(),
          );
        },
      )),
      ]),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryOrange,
        onPressed: () async {
          final added = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddHorseScreen()),
          );
          if (added == true) _refresh();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHorseCard(Map<String, dynamic> horse) {
    final imageUrl = (horse['ImageURL'] ?? '').toString();
    final breed = (horse['Breed'] ?? '').toString();
    final age = horse['Age'];
    final notes = (horse['Notes'] ?? '').toString();
    return InkWell(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EditHorseScreen(horse: horse)),
        );
        if (changed == true) _refresh();
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(imageUrl, height: 210, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Image.asset('Assets/Images/arena.jpg', height: 210, width: double.infinity, fit: BoxFit.cover))
            else
              Image.asset('Assets/Images/arena.jpg', height: 210, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(height: 210, color: AppColors.deepGreen, child: const Center(child: Icon(Icons.pets, color: Colors.white70, size: 44)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (breed.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.peachTint, borderRadius: BorderRadius.circular(999)),
                    child: Text(breed.toUpperCase(), style: const TextStyle(color: AppColors.amber, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
                  ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: Text((horse['Name'] ?? 'Horse').toString(),
                      style: GoogleFonts.fraunces(color: AppColors.cream, fontSize: 30, fontWeight: FontWeight.w600))),
                  const Icon(Icons.north_east, color: AppColors.orangeSoft, size: 22),
                ]),
                const SizedBox(height: 4),
                Text(_details(horse), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 10),
                  Text('“$notes”', style: GoogleFonts.fraunces(color: AppColors.textSecondary, fontSize: 15, fontStyle: FontStyle.italic)),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                    onPressed: () => _deleteHorse(horse),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
