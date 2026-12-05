import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import 'add_livery_screen.dart';

/// Real livery list from tblLivery, with the owner's name from tblUser.
/// One honest limit: tblLivery only stores UserID, StartDate and
/// EndDate — there is no horse name, stable number or package type
/// in the database, so this screen shows what is actually stored
/// instead of inventing horses like "Thunder" or "Bella".
class LiveryHomeScreen extends StatefulWidget {
  const LiveryHomeScreen({super.key});

  @override
  State<LiveryHomeScreen> createState() => _LiveryHomeScreenState();
}

class _LiveryHomeScreenState extends State<LiveryHomeScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadLiveries();
  }

  Future<List<Map<String, dynamic>>> _loadLiveries() async {
    final client = Supabase.instance.client;
    final rows = await client
        .from('tblLivery')
        .select('LiveryID, UserID, StartDate, EndDate')
        .order('StartDate', ascending: false);

    final liveries = (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();

    // Owner names in one query.
    final userIds = liveries
        .map((row) => row['UserID']?.toString())
        .whereType<String>()
        .toSet()
        .toList();
    final Map<String, String> namesById = {};
    if (userIds.isNotEmpty) {
      final userRows = await client
          .from('tblUser')
          .select('UserID, FirstName, Surname')
          .inFilter('UserID', userIds);
      for (final row in (userRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        final name =
            '${map['FirstName'] ?? ''} ${map['Surname'] ?? ''}'.trim();
        if (name.isNotEmpty) namesById[map['UserID'].toString()] = name;
      }
    }
    for (final row in liveries) {
      row['ownerName'] =
          namesById[row['UserID']?.toString()] ?? 'Customer';
    }
    return liveries;
  }

  bool _isActive(Map<String, dynamic> livery) {
    final end = livery['EndDate'];
    if (end == null || end.toString().isEmpty) return true;
    final endDate = DateTime.tryParse(end.toString());
    if (endDate == null) return true;
    final today = DateTime.now();
    return !DateTime(today.year, today.month, today.day)
        .isAfter(DateTime(endDate.year, endDate.month, endDate.day));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Livery Management',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryOrange,
        onPressed: () async {
          final added = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddLiveryScreen()),
          );
          if (added == true) {
            setState(() => _future = _loadLiveries());
          }
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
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
                  'Could not load liveries. Please try again.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          final liveries = snapshot.data ?? [];
          final activeCount = liveries.where(_isActive).length;
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildSummaryCard(liveries.length, activeCount),
              const SizedBox(height: 20),
              const Text(
                'Active Liveries',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              if (liveries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No liveries yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 15),
                  ),
                )
              else
                ...liveries.map((livery) => _buildLiveryTile(livery)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(int total, int active) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(label: 'Total Liveries', value: '$total'),
          _StatItem(label: 'Active', value: '$active'),
          _StatItem(label: 'Ended', value: '${total - active}'),
        ],
      ),
    );
  }

  Widget _buildLiveryTile(Map<String, dynamic> livery) {
    final owner = (livery['ownerName'] ?? 'Customer').toString();
    final start = (livery['StartDate'] ?? '').toString();
    final end = livery['EndDate'];
    final active = _isActive(livery);
    final dates = (end == null || end.toString().isEmpty)
        ? 'From $start • Ongoing'
        : '$start — ${end.toString()}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.home_work_outlined,
              color: AppColors.primaryOrange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  owner,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dates,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Text(
            active ? 'Active' : 'Ended',
            style: TextStyle(
              color: active
                  ? AppColors.statusGreen
                  : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primaryOrange,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
