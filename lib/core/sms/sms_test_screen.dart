import 'package:flutter/material.dart';

import 'parsed_transaction.dart';
import 'sms_inbox_service.dart';

/// Temporary screen to check that SMS reading works.
/// We will replace it with the real Dashboard later.
class SmsTestScreen extends StatefulWidget {
  const SmsTestScreen({super.key});

  @override
  State<SmsTestScreen> createState() => _SmsTestScreenState();
}

class _SmsTestScreenState extends State<SmsTestScreen> {
  final _service = SmsInboxService();
  List<ParsedTransaction> _items = [];
  bool _loading = false;
  String _message = 'Press the button to read SMS';

  Future<void> _load() async {
    setState(() => _loading = true);

    final allowed = await _service.requestPermission();
    if (!allowed) {
      setState(() {
        _loading = false;
        _message = 'SMS permission denied';
      });
      return;
    }

    try {
      final list = await _service.readTransactions();
      setState(() {
        _items = list;
        _loading = false;
        _message = list.isEmpty ? 'No bank transactions found' : '';
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _message = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMS Transactions (test)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _load,
        icon: const Icon(Icons.sms),
        label: const Text('Read SMS'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(child: Text(_message))
          : ListView.separated(
              itemCount: _items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final t = _items[i];
                return ListTile(
                  leading: Icon(
                    t.isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                    color: t.isExpense ? Colors.red : Colors.green,
                  ),
                  title: Text(t.description),
                  subtitle: Text(t.date.toString().substring(0, 16)),
                  trailing: Text(
                    '${t.isExpense ? '-' : '+'} LKR ${t.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: t.isExpense ? Colors.red : Colors.green,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
