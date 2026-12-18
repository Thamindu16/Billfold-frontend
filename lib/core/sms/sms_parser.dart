import 'parsed_transaction.dart';

/// Reads a bank SMS and finds the amount, shop and date.
///
/// This is "deterministic" code: the same SMS always gives the same result.
/// It uses fixed rules (regular expressions), no machine learning.
///
/// NOTE: The rules were written for common LKR bank SMS styles and tested
/// with example SMS only. Real bank SMS may be different. When you find an
/// SMS that is not read correctly, add it to the test file and improve the
/// rules.
class SmsParser {
  SmsParser._();

  // ---- Rules (regular expressions) ----------------------------------------

  // SMS with a one-time password. We never read these.
  static final RegExp _otp = RegExp(
    r'\b(otp|one[- ]time (pass(word)?|pin)|verification code)\b',
    caseSensitive: false,
  );

  // "credit card" and "debit card" must not count as money words.
  static final RegExp _cardPhrase = RegExp(
    r'\b(credit|debit) card\b',
    caseSensitive: false,
  );

  // Words that mean money went out.
  static final RegExp _debitWord = RegExp(
    r'\b(debited|spent|purchase|purchased|withdrawn|withdrawal|paid|payment|sent|transferred|transfer|charged)\b',
    caseSensitive: false,
  );

  // Words that mean money came in.
  static final RegExp _creditWord = RegExp(
    r'\b(credited|received|deposited|deposit|salary|refunded|refund)\b',
    caseSensitive: false,
  );

  // "Rs. 1,250.50", "Rs.1250", "LKR 2,650.00"
  static final RegExp _amount = RegExp(
    r'\b(?:LKR|Rs)\.?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  // If the text before an amount ends with these words, it is the balance
  // or a fee, not the main amount.
  static final RegExp _skipBefore = RegExp(
    r'(bal(?:ance)?|avl|avail(?:able)?|fee|fees|charge|charges)[\s.:]*$',
    caseSensitive: false,
  );

  // Where a shop name stops.
  static const String _end =
      r'(?=\s+(?:on|dated|using|via|ref|avl|available|bal|balance|a/c|at|successful|successfully|completed|received|is|was|has)\b|\s+\d{1,2}[/\-]\d{1,2}|[.,;](?:\s|$)|$)';

  static final RegExp _at =
      RegExp(r'\bat\s+(.+?)' + _end, caseSensitive: false);
  static final RegExp _to =
      RegExp(r'\b(?:to|towards)\s+(.+?)' + _end, caseSensitive: false);
  static final RegExp _from =
      RegExp(r'\bfrom\s+(.+?)' + _end, caseSensitive: false);
  static final RegExp _ref =
      RegExp(r'\bref(?:erence)?\s*[:\-]?\s*(.+?)' + _end, caseSensitive: false);

  // Words that show the match is not a shop name ("to your account").
  static final RegExp _badStart = RegExp(
    r'^(your|a/c|acc|account|card|the|you)\b',
    caseSensitive: false,
  );

  // 18/12/2026, 18-12-26
  static final RegExp _dateDmy = RegExp(
    r'\b(\d{1,2})[/\-](\d{1,2})[/\-](\d{4}|\d{2})\b',
  );

  // 18-Dec-2026, 18 Dec 2026, 18DEC26
  static final RegExp _dateMonthName = RegExp(
    r'\b(\d{1,2})[\s\-]?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\b[\s\-,]*(\d{4}|\d{2})?',
    caseSensitive: false,
  );

  // 11/11 (no year)
  static final RegExp _dateDm = RegExp(r'\b(\d{1,2})[/\-](\d{1,2})\b');

  // 18:42, 18:42:10, 7:42 PM
  static final RegExp _time = RegExp(
    r'\b(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(am|pm)?\b',
    caseSensitive: false,
  );

  static const Map<String, int> _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  // ---- Main function ------------------------------------------------------

  /// Reads one SMS.
  ///
  /// [receivedAt] is the time the SMS arrived on the phone. It is used when
  /// the SMS has no date inside it.
  ///
  /// Returns null if the SMS is not a money transaction
  /// (OTP, offers, balance alerts, other currencies, etc.).
  static ParsedTransaction? parse(String smsText, {DateTime? receivedAt}) {
    final fallback = receivedAt ?? DateTime.now();
    final text = smsText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || _otp.hasMatch(text)) return null;

    final amount = _findAmount(text);
    if (amount == null) return null;

    // Take away "credit card" / "debit card" before looking for money words.
    final noCardText = text.replaceAll(_cardPhrase, 'card');
    final debitAt = noCardText.indexOf(_debitWord);
    final creditAt = noCardText.indexOf(_creditWord);
    if (debitAt < 0 && creditAt < 0) return null;

    // The money word that comes first decides the type.
    final isExpense = creditAt < 0 || (debitAt >= 0 && debitAt < creditAt);

    return ParsedTransaction(
      amount: amount,
      isExpense: isExpense,
      merchant: _findMerchant(text, isExpense),
      date: _findDate(text, fallback),
      rawText: text,
    );
  }

  // ---- Helpers ------------------------------------------------------------

  static double? _findAmount(String text) {
    for (final m in _amount.allMatches(text)) {
      final before = text.substring(0, m.start);
      if (_skipBefore.hasMatch(before)) continue; // balance or fee
      final value = double.tryParse(m.group(1)!.replaceAll(',', ''));
      if (value != null && value > 0) return value;
    }
    return null;
  }

  static String? _findMerchant(String text, bool isExpense) {
    final order = isExpense
        ? [_at, _to, _from, _ref]
        : [_from, _at, _to, _ref];
    for (final re in order) {
      for (final m in re.allMatches(text)) {
        final cleaned = _cleanMerchant(m.group(1)!);
        if (cleaned != null) return cleaned;
      }
    }
    return null;
  }

  static String? _cleanMerchant(String raw) {
    var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'[.,;:\-\s]+$'), '');
    if (s.length > 40) s = s.substring(0, 40).trim();
    if (!RegExp(r'^[A-Za-z]').hasMatch(s) || _badStart.hasMatch(s)) {
      return null;
    }
    return s;
  }

  static DateTime _findDate(String text, DateTime fallback) {
    int day, month, year;

    final dmy = _dateDmy.firstMatch(text);
    final named = dmy == null ? _dateMonthName.firstMatch(text) : null;
    final dm = (dmy == null && named == null) ? _dateDm.firstMatch(text) : null;

    if (dmy != null) {
      day = int.parse(dmy.group(1)!);
      month = int.parse(dmy.group(2)!);
      year = int.parse(dmy.group(3)!);
    } else if (named != null) {
      day = int.parse(named.group(1)!);
      month = _months[named.group(2)!.toLowerCase()]!;
      year = named.group(3) != null ? int.parse(named.group(3)!) : fallback.year;
    } else if (dm != null) {
      day = int.parse(dm.group(1)!);
      month = int.parse(dm.group(2)!);
      year = fallback.year;
    } else {
      return fallback;
    }

    if (year < 100) year += 2000;
    if (month < 1 || month > 12 || day < 1 || day > 31) return fallback;

    var hour = 0, minute = 0, second = 0;
    final t = _time.firstMatch(text);
    if (t != null) {
      hour = int.parse(t.group(1)!);
      minute = int.parse(t.group(2)!);
      second = t.group(3) != null ? int.parse(t.group(3)!) : 0;
      final ampm = (t.group(4) ?? '').toLowerCase();
      if (ampm == 'pm' && hour < 12) hour += 12;
      if (ampm == 'am' && hour == 12) hour = 0;
      if (hour > 23 || minute > 59 || second > 59) {
        hour = 0;
        minute = 0;
        second = 0;
      }
    }

    final result = DateTime(year, month, day, hour, minute, second);
    // DateTime moves 31 Feb to March. If that happened, the date was wrong.
    if (result.month != month) return fallback;
    return result;
  }
}
