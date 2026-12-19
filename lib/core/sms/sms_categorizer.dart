import 'parsed_transaction.dart';

/// Step 5: simple keyword (rule-based) categorizer.
/// This is the BASELINE for the research: later the ML model will be
/// compared against this one.
class SmsCategorizer {
  // Order matters: the first matching rule wins.
  static final List<MapEntry<String, RegExp>> _rules = [
    _rule('Cash', r'atm|cash withdrawal|cash w/d|withdrawn'),
    _rule('Fees', r'service charge|fees?|commission'),
    _rule(
      'Utilities',
      r'ceb|leco|electricity|water board|nwsdb|dialog|mobitel|slt|hutch|airtel|telecom|broadband',
    ),
    _rule(
      'Transport',
      r'uber|pickme|fuel|petrol|diesel|ceypetco|lanka ioc|highway|bus|train|taxi',
    ),
    _rule(
      'Food',
      r'keells|cargills|food city|glomark|arpico|kfc|pizza|domino|mcdonald|burger|bakery|restaurant|cafe|hotel',
    ),
    _rule(
      'Healthcare',
      r'pharmacy|hospital|osusala|nawaloka|asiri|durdans|lanka hospitals|clinic|medical|channel',
    ),
    _rule(
      'Education',
      r'school|university|campus|tuition|course|sliit|nsbm|iit|cinec',
    ),
    _rule(
      'Entertainment',
      r'netflix|spotify|youtube|cinema|scope|movie|steam|playstation',
    ),
    _rule('Shopping', r'odel|daraz|fashion bug|cool planet|mall|store|shop'),
    _rule('Rent', r'rent|lease'),
    _rule('Transfer', r'transfer|ceft|slips'),
  ];

  static MapEntry<String, RegExp> _rule(String name, String words) =>
      MapEntry(name, RegExp('\\b(?:$words)\\b', caseSensitive: false));

  static final RegExp _salary = RegExp(
    r'\b(?:salary|payroll|wages)\b',
    caseSensitive: false,
  );

  /// Returns a category name for the transaction.
  static String categorize(ParsedTransaction t) {
    final text = '${t.merchant ?? ''} ${t.rawText}';

    if (!t.isExpense && _salary.hasMatch(text)) return 'Salary';

    for (final rule in _rules) {
      if (rule.value.hasMatch(text)) return rule.key;
    }

    return t.isExpense ? 'Uncategorized' : 'Income';
  }
}
