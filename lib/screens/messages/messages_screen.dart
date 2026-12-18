import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_colours.dart';
import '../../services/activity_log.dart';

/// Messages with Sharon at April Farm.
///
/// Arena Hire opens this screen with a prefilled enquiry sitting in
/// the text box, ready to send or edit, because arena hire is
/// arranged by contacting Sharon rather than instant booking.
/// Sending logs the enquiry to the admin Recent Activity feed and
/// shows an automatic reply. Full two-way chat history is still
/// to be built, so bubbles live for this session only.
class MessagesScreen extends StatefulWidget {
  final String? prefill;
  final String? enquiryType;

  const MessagesScreen({super.key, this.prefill, this.enquiryType});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late final TextEditingController _controller;
  final List<Map<String, String>> _bubbles = [];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.prefill ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _bubbles.add({'from': 'me', 'text': text});
      _controller.clear();
    });
    final isArena = widget.enquiryType == 'arena_hire';
    await logActivity(
      isArena ? 'arena_hire_enquiry' : 'customer_message',
      isArena ? 'Arena hire enquiry: $text' : 'Customer message: $text',
    );
    if (!mounted) return;
    setState(() {
      _bubbles.add({
        'from': 'sharon',
        'text': isArena
            ? 'Thanks for getting in touch about arena hire. Sharon will reply with availability and prices as soon as she can.'
            : 'Thanks for your message. Sharon will reply as soon as she can.',
      });
    });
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
                      'SQ',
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
                          'Sharon Quant',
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
            child: _bubbles.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Say hello to Sharon, or send the arena hire '
                        'enquiry below.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _bubbles.length,
                    itemBuilder: (context, i) {
                      final bubble = _bubbles[i];
                      final mine = bubble['from'] == 'me';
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
                                MediaQuery.of(context).size.width * 0.78,
                          ),
                          decoration: BoxDecoration(
                            color: mine
                                ? AppColors.deepGreen
                                : AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            bubble['text'] ?? '',
                            style: const TextStyle(
                              color: AppColors.cream,
                              fontSize: 13,
                              height: 1.35,
                            ),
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
                      hintText: 'Message Sharon…',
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
