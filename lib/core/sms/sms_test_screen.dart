import 'package:flutter/material.dart';

import 'sms_categorizer.dart';
import 'sms_transaction_store.dart';

/// Screen that shows the transactions read from SMS.
class SmsTestScreen extends StatelessWidget {
  const SmsTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = SmsTransactionStore();

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.items;

        return Scaffold(
          appBar: AppBar(title: const Text('SMS Transactions')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: store.loading ? null : () => store.load(),
            icon: const Icon(Icons.sms),
            label: const Text('Read SMS'),
          ),
          body: store.loading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
              ? Center(
                  child: Text(
                    store.error ?? 'Press "Read SMS" to load transactions',
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final t = items[i];
                    final color = t.isExpense ? Colors.red : Colors.green;
                    return ListTile(
                      leading: Icon(
                        t.isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                        color: color,
                      ),
                      title: Text(t.description),
                      subtitle: Text(
                        '${SmsCategorizer.categorize(t)} · ${t.date.toString().substring(0, 16)}',
                      ),
                      trailing: Text(
                        '${t.isExpense ? '-' : '+'} LKR ${t.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
