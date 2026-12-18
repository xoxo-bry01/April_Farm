import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app_colours.dart';
import '../../messages/messages_screen.dart';

/// Admin inbox: one row per customer who has messaged, like
/// WhatsApp. Tap a row to open that customer's thread.
class AdminMessagesInboxScreen extends StatefulWidget {
  const AdminMessagesInboxScreen({super.key});

  @override
  State<AdminMessagesInboxScreen> createState() =>
      _AdminMessagesInboxScreenState();
}

class _AdminMessagesInboxScreenState extends State<AdminMessagesInboxScreen> {
  List<Map<String, dynamic>> _threads = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final client = Supabase.instance.client;
      final rows = await client
          .from('tblMessage')
          .select()
          .order('CreatedAt', ascending: false);
      final messages = (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();

      final byCustomer = <String, Map<String, dynamic>>{};
      for (final msg in messages) {
        final customerId = msg['CustomerID']?.toString();
        if (customerId == null) continue;
        byCustomer.putIfAbsent(customerId, () => msg);
      }

      final threads = <Map<String, dynamic>>[];
      for (final entry in byCustomer.entries) {
        var name = 'Customer';
        var photo = '';
        try {
          final user = await client
              .from('tblUser')
              .select('FirstName, Surname, Username, ProfileImage')
              .eq('UserID', entry.key)
              .maybeSingle();
          if (user != null) {
            final first = (user['FirstName'] ?? '').toString().trim();
            final surname = (user['Surname'] ?? '').toString().trim();
            final joined =
                [first, surname].where((s) => s.isNotEmpty).join(' ');
            name = joined.isNotEmpty
                ? joined
                : (user['Username'] ?? 'Customer').toString();
            photo = (user['ProfileImage'] ?? '').toString();
          }
        } catch (e) {
          debugPrint('Could not load customer name: $e');
        }
        threads.add({
          'customerId': entry.key,
          'name': name,
          'photo': photo,
          'last': entry.value,
        });
      }

      if (!mounted) return;
      setState(() {
        _threads = threads;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Could not load inbox: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load messages. Is tblMessage set up?';
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AF';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('YOUR YARD, YOUR PEOPLE',
                      style: TextStyle(
                          color: AppColors.orangeSoft,
                          fontSize: 11,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Text('Messages',
                          style: GoogleFonts.fraunces(
                              color: AppColors.cream,
                              fontSize: 34,
                              fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh,
                          color: AppColors.cream),
                      onPressed: _load,
                    ),
                  ]),
                  const SizedBox(height: 4),
                  const Text('One thread per customer.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 18),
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
                                    fontSize: 13)),
                          ),
                        )
                      : _threads.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No chats yet. When a customer messages '
                                  'the yard, their thread appears here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                      height: 1.4),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: _threads.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final thread = _threads[index];
                                final last =
                                    thread['last'] as Map<String, dynamic>;
                                final photo = thread['photo'].toString();
                                return InkWell(
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => MessagesScreen(
                                          isAdmin: true,
                                          customerId:
                                              thread['customerId'].toString(),
                                          customerName:
                                              thread['name'].toString(),
                                        ),
                                      ),
                                    );
                                    _load();
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardSurface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.06)),
                                    ),
                                    child: Row(children: [
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: AppColors.warmSunset),
                                        clipBehavior: Clip.antiAlias,
                                        child: photo.isNotEmpty
                                            ? Image.memory(
                                                base64Decode(photo),
                                                fit: BoxFit.cover)
                                            : Center(
                                                child: Text(
                                                    _initials(thread['name']
                                                        .toString()),
                                                    style: GoogleFonts.fraunces(
                                                        color: const Color(
                                                            0xFF2B1A0E),
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w600))),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(children: [
                                              Expanded(
                                                child: Text(
                                                    thread['name'].toString(),
                                                    style: GoogleFonts.fraunces(
                                                        color: AppColors.cream,
                                                        fontSize: 17,
                                                        fontWeight:
                                                            FontWeight.w600)),
                                              ),
                                              if (last['EnquiryType'] ==
                                                  'arena_hire')
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                                  decoration: BoxDecoration(
                                                      color:
                                                          AppColors.peachTint,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999)),
                                                  child: const Text(
                                                      'ARENA HIRE',
                                                      style: TextStyle(
                                                          color: AppColors.amber,
                                                          fontSize: 9,
                                                          letterSpacing: 1.1,
                                                          fontWeight:
                                                              FontWeight.w700)),
                                                ),
                                            ]),
                                            const SizedBox(height: 4),
                                            Text(
                                              (last['Body'] ?? '').toString(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.chevron_right,
                                          color: AppColors.textSecondary),
                                    ]),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
