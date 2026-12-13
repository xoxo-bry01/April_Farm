import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import 'create_invoice_screen.dart';
import 'invoice_detail_screen.dart';

/// Invoices: real rows from tblInvoice, newest first.
/// Search filters by invoice number, customer or status.
class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  List<Map<String, dynamic>> _invoices = [];
  Map<String, String> _namesById = {};
  String _search = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    try {
      final client = Supabase.instance.client;
      final rows = await client
          .from('tblInvoice')
          .select('InvoiceID, UserID, BookingID, "InvoiceNo.", TotalAmount, Status, DateIssued, DueDate')
          .order('DateIssued', ascending: false);
      final invoices = (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();

      final userIds = invoices
          .map((i) => i['UserID']?.toString())
          .whereType<String>()
          .toSet()
          .toList();
      final names = <String, String>{};
      if (userIds.isNotEmpty) {
        final userRows = await client
            .from('tblUser')
            .select('UserID, FirstName, Surname, EmailAddress')
            .inFilter('UserID', userIds);
        for (final row in (userRows as List)) {
          final map = Map<String, dynamic>.from(row as Map);
          final name =
              '${map['FirstName'] ?? ''} ${map['Surname'] ?? ''}'.trim();
          names[map['UserID'].toString()] =
              name.isEmpty ? (map['EmailAddress'] ?? 'Customer').toString() : name;
        }
      }

      if (!mounted) return;
      setState(() {
        _invoices = invoices;
        _namesById = names;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Could not load invoices: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _clientName(Map<String, dynamic> invoice) =>
      _namesById[invoice['UserID']?.toString()] ?? 'Customer';

  List<Map<String, dynamic>> get _visible {
    if (_search.isEmpty) return _invoices;
    final query = _search.toLowerCase();
    return _invoices.where((invoice) {
      final haystack =
          '${invoice['InvoiceNo.'] ?? ''} ${_clientName(invoice)} ${invoice['Status'] ?? ''}'
              .toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Invoices',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              onChanged: (value) => setState(() => _search = value.trim()),
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search invoices...',
                hintStyle: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.cardSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryOrange,
                    ),
                  )
                : _visible.isEmpty
                    ? const Center(
                        child: Text(
                          'No invoices yet. Tap + to create one.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final invoice = _visible[index];
                          return _buildInvoiceCard(context, invoice);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryOrange,
        onPressed: () async {
          final changed = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()),
          );
          if (changed == true) _loadInvoices();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildInvoiceCard(
    BuildContext context,
    Map<String, dynamic> invoice,
  ) {
    final status = (invoice['Status'] ?? 'Unpaid').toString();
    final isPaid = status.toLowerCase() == 'paid';
    final amount = double.tryParse('${invoice['TotalAmount']}') ?? 0;
    return GestureDetector(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceDetailScreen(
              invoice: invoice,
              clientName: _clientName(invoice),
            ),
          ),
        );
        if (changed == true) _loadInvoices();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (invoice['InvoiceNo.'] ?? 'Invoice').toString(),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _clientName(invoice),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '£${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppColors.primaryOrange,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: (isPaid ? AppColors.statusGreen : AppColors.statusRed)
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: isPaid ? AppColors.statusGreen : AppColors.statusRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
