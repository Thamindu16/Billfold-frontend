/// One transaction read from a bank SMS.
class ParsedTransaction {
  /// Amount in LKR (always positive).
  final double amount;

  /// true = money went out (expense), false = money came in (income).
  final bool isExpense;

  /// Shop or person name from the SMS. Null if we could not find one.
  final String? merchant;

  /// Date and time of the transaction.
  final DateTime date;

  /// The original SMS text (cleaned of extra spaces).
  final String rawText;

  const ParsedTransaction({
    required this.amount,
    required this.isExpense,
    required this.merchant,
    required this.date,
    required this.rawText,
  });

  /// Text to show in the transaction list.
  String get description => merchant ?? 'Bank transaction';

  @override
  String toString() =>
      'ParsedTransaction(${isExpense ? 'expense' : 'income'} $amount, '
      '$merchant, $date)';
}
