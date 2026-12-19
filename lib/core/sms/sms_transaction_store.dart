import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'parsed_transaction.dart';
import 'sms_inbox_service.dart';

/// One shared place that keeps the transactions read from SMS.
/// Any screen can listen to it and update when the list changes.
class SmsTransactionStore extends ChangeNotifier {
  static final SmsTransactionStore _instance = SmsTransactionStore._internal();
  factory SmsTransactionStore() => _instance;
  SmsTransactionStore._internal();

  final SmsInboxService _service = SmsInboxService();

  List<ParsedTransaction> _items = [];
  bool _loading = false;
  String? _error;

  List<ParsedTransaction> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  String? get error => _error;

  double get totalIncome =>
      _items.where((t) => !t.isExpense).fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense =>
      _items.where((t) => t.isExpense).fold(0.0, (sum, t) => sum + t.amount);

  /// Reads the SMS inbox.
  /// [askPermission] = true  -> shows the permission popup if needed.
  /// [askPermission] = false -> only reads if permission was already given
  ///                            (used silently when the Dashboard opens).
  Future<bool> load({bool askPermission = true}) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final allowed = askPermission
          ? await _service.requestPermission()
          : await Permission.sms.isGranted;

      if (!allowed) {
        _error = askPermission ? 'SMS permission denied' : null;
        return false;
      }

      _items = await _service.readTransactions();
      return true;
    } catch (e) {
      _error = 'Error: $e';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
