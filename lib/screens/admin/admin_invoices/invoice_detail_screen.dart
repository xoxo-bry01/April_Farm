import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../services/activity_log.dart';

/// One real invoice, with a button to mark it paid or unpaid.
class InvoiceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> invoice;
  final String clientName;

  const InvoiceDetailScreen({
    super.key,
    required this.invoice,
    required this.clientName,
  });

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  late String _status;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _status = (widget.invoice['Status'] ?? 'Unpaid').toString();
  }

  bool get _isPaid => _status.toLowerCase() == 'paid';

  String _dateText(Object? value) {
    final date = DateTime.tryParse('${value ?? ''}');
    if (date == null) return 'Not set';
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _togglePaid() async {
    final newStatus = _isPaid ? 'Unpaid' : 'Paid';
    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client
          .from('tblInvoice')
          .update({'Status': newStatus})
          .eq('InvoiceID', widget.invoice['InvoiceID'].toString());
      await logActivity(
        'invoice_updated',
        'Invoice ${widget.invoice['InvoiceNo.']} marked $newStatus',
      );
      if (!mounted) return;
      setState(() => _status = newStatus);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invoice marked $newStatus.')),
      );
    } catch (e) {
      debugPrint('Could not update invoice: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update this invoice.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount =
        double.tryParse('${widget.invoice['TotalAmount']}') ?? 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context, true),
        ),
        title: const Text(
          'Invoice Details',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    'Invoice No',
                    (widget.invoice['InvoiceNo.'] ?? '').toString(),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow('Customer', widget.clientName),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                      'Amount', '£${amount.toStringAsFixed(2)}'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Status', _status),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                      'Date Issued', _dateText(widget.invoice['DateIssued'])),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                      'Due Date', _dateText(widget.invoice['DueDate'])),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSaving ? null : _togglePaid,
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isPaid ? 'Mark as Unpaid' : 'Mark as Paid',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
