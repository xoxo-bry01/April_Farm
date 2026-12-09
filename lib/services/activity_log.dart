import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Logs one admin action into tblActivityLog, so the admin dashboard
/// can show a Recent Activity feed. Logging must never break the
/// action itself, so every failure is swallowed and just printed.
///
/// [referenceId] is the ID of the thing the action was about
/// (for example a BookingID), so tapping the feed entry can open it.
Future<void> logActivity(String action, String description,
    {String? referenceId}) async {
  try {
    final user = Supabase.instance.client.auth.currentUser;
    await Supabase.instance.client.from('tblActivityLog').insert({
      'ActivityID': _newUuid(),
      'UserID': user?.id,
      'Action': action,
      'Description': description,
      'ReferenceID': referenceId,
      'CreatedAt': DateTime.now().toIso8601String(),
    });
  } catch (e) {
    debugPrint('Could not log activity: $e');
  }
}

String _newUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int i) => bytes[i].toRadixString(16).padLeft(2, '0');
  return '${hex(0)}${hex(1)}${hex(2)}${hex(3)}-${hex(4)}${hex(5)}-'
      '${hex(6)}${hex(7)}-${hex(8)}${hex(9)}-'
      '${hex(10)}${hex(11)}${hex(12)}${hex(13)}${hex(14)}${hex(15)}';
}