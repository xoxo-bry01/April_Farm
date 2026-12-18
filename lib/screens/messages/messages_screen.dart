import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../../services/activity_log.dart';

/// Real saved chat in tblMessage. Customer sees their thread with
/// Sharon; admin sees every customer message and can reply.
/// Arena Hire opens this with a prefilled enquiry in the text box.
class MessagesScreen extends StatefulWidget {
  final String? prefill;
  final String? enquiryType;
  final bool isAdmin;
  final String? customerId;
  final String? customerName;

  const MessagesScreen({
    super.key,
    this.prefill,
    this.enquiryType,
    this.isAdmin = false,
    this.customerId,
    this.customerName,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late final TextEditingController _controller;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  String? _error;
  String? _replyToUserId;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.prefill ?? '');
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int i) => bytes[i].toRadixString(16).padLeft(2, '0');
    return '${hex(0)}${hex(1)}${hex(2)}${hex(3)}-${hex(4)}${hex(5)}-'
        '${hex(6)}${hex(7)}-${hex(8)}${hex(9)}-'
        '${hex(10)}${hex(11)}${hex(12)}${hex(13)}${hex(14)}${hex(15)}';
  }

  Future<void> _load() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      var query = Supabase.instance.client.from('tblMessage').select();
      if (widget.customerId != null) {
        query = query.eq('CustomerID', widget.customerId!);
      } else if (!widget.isAdmin && user != null) {
        query = query.eq('CustomerID', user.id);
      }
      final rows = await query.order('CreatedAt', ascending: true);
      if (!mounted) return;
      setState(() {
        _messages = (rows as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        _loading = false;
        _error = null;
        if (widget.isAdmin && _messages.isNotEmpty) {
          _replyToUserId = _messages.last['CustomerID']?.toString();
        }
      });
    } catch (e) {
      debugPrint('Could not load messages: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Chat is not set up yet. The tblMessage table '
            'needs creating in Supabase first.';
      });
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final customerId = widget.customerId ?? (widget.isAdmin ? _replyToUserId : user.id);
    if (customerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No customer message to reply to yet.')),
      );
      return;
    }
    try {
      await Supabase.instance.client.from('tblMessage').insert({
        'MessageID': _uuid(),
        'CustomerID': customerId,
        'SenderID': user.id,
        'SenderRole': widget.isAdmin ? 'admin' : 'customer',
        'Body': text,
        'EnquiryType': widget.enquiryType,
        'CreatedAt': DateTime.now().toIso8601String(),
      });
      _controller.clear();
      if (!widget.isAdmin && widget.enquiryType == 'arena_hire') {
        await logActivity('arena_hire_enquiry', 'Arena hire enquiry: $text');
        await Supabase.instance.client.from('tblMessage').insert({
          'MessageID': _uuid(),
          'CustomerID': customerId,
          'SenderID': null,
          'SenderRole': 'admin',
          'Body': 'Thanks for getting in touch about arena hire. '
              'Sharon will reply with availability and prices as soon as she can.',
          'EnquiryType': 'arena_hire',
          'CreatedAt': DateTime.now().toIso8601String(),
        });
      }
      await _load();
    } catch (e) {
      debugPrint('Could not send message: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send: $e')),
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
        title: Text(
          'Messages',
          style: GoogleFonts.fraunces(
            color: AppColors.cream,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.cream),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.peachTint,
                    child: Text(
                      widget.isAdmin ? 'AF' : 'SQ',
                      style: GoogleFonts.fraunces(
                        color: AppColors.orangePale,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isAdmin
                              ? (widget.customerName ?? 'Customer messages')
                              : 'Sharon Quant',
                          style: GoogleFonts.fraunces(
                            color: AppColors.cream,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'April Farm, Headley',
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
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.orangeSoft))
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  height: 1.4)),
                        ),
                      )
                    : _messages.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'No messages yet. Say hello below.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _messages.length,
                            itemBuilder: (context, i) {
                              final msg = _messages[i];
                              final fromAdmin =
                                  msg['SenderRole'] == 'admin';
                              final mine =
                                  widget.isAdmin ? fromAdmin : !fromAdmin;
                              return Align(
                                alignment: mine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width *
                                            0.78,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mine
                                        ? const Color(0xFF2E7D4F)
                                        : AppColors.cardSurface,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (msg['EnquiryType'] ==
                                          'arena_hire')
                                        const Padding(
                                          padding:
                                              EdgeInsets.only(bottom: 4),
                                          child: Text('ARENA HIRE ENQUIRY',
                                              style: TextStyle(
                                                  color: AppColors.amber,
                                                  fontSize: 9,
                                                  letterSpacing: 1.2,
                                                  fontWeight:
                                                      FontWeight.w700)),
                                        ),
                                      Text(
                                        (msg['Body'] ?? '').toString(),
                                        style: const TextStyle(
                                          color: AppColors.cream,
                                          fontSize: 13,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: 3,
                    minLines: 1,
                    style:
                        const TextStyle(color: AppColors.cream, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: widget.isAdmin
                          ? 'Reply to customer…'
                          : 'Message Sharon…',
                      hintStyle: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                      filled: true,
                      fillColor: AppColors.cardSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: _send,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.orangeSoft,
                    foregroundColor: const Color(0xFF2B1A0E),
                  ),
                  icon: const Icon(Icons.send, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
