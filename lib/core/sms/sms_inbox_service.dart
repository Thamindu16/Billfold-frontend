import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';

import 'parsed_transaction.dart';
import 'sms_parser.dart';

/// Reads the phone's SMS inbox (Android only) and turns bank SMS
/// into a list of [ParsedTransaction].
class SmsInboxService {
  final SmsQuery _query = SmsQuery();

  /// Asks the user for READ_SMS permission. Returns true if allowed.
  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  /// Reads the latest [count] inbox messages and keeps only the ones
  /// the parser understands as a transaction (newest first).
  Future<List<ParsedTransaction>> readTransactions({int count = 500}) async {
    final messages = await _query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: count,
    );

    final result = <ParsedTransaction>[];
    for (final m in messages) {
      final body = m.body;
      if (body == null || body.isEmpty) continue;

      final t = SmsParser.parse(body, receivedAt: m.date);
      if (t != null) result.add(t);
    }

    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }
}
