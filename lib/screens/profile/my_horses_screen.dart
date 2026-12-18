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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
    return InkWell(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EditHorseScreen(horse: horse)),
        );
        if (changed == true) _refresh();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            _HorseAvatar(imageUrl: (horse['ImageURL'] ?? '').toString()),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (horse['Name'] ?? 'Horse').toString(),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _details(horse),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => _deleteHorse(horse),
            ),
          ],
        ),
      ),
    );
  }
}