import 'package:flutter_test/flutter_test.dart';
import 'package:billfold/core/sms/sms_parser.dart';

// IMPORTANT: These SMS texts are EXAMPLES made up for testing.
// They are not copied from a real bank. When you get real SMS
// (account number, balance and name hidden), add them here.

void main() {
  // Used when the SMS has no date inside it.
  final received = DateTime(2026, 12, 18, 9, 0);

  test('debit at a shop, date without year', () {
    final r = SmsParser.parse(
      'Your a/c ***4417 was debited Rs. 1,250.50 at KEELLS SUPER '
      'on 11/11 18:42. Avl Bal Rs. 45,000.00',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(1250.50, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'KEELLS SUPER');
    expect(r.date, DateTime(2026, 11, 11, 18, 42));
  });

  test('card spend with LKR and balance after it', () {
    final r = SmsParser.parse(
      'LKR 2,650.00 spent at PICKME COLOMBO using card ending 4417 '
      'on 18/12/2026 10:00. Avl Bal: LKR 12,300.50',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(2650.00, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'PICKME COLOMBO');
    expect(r.date, DateTime(2026, 12, 18, 10, 0));
  });

  test('salary credit uses the Ref text as name', () {
    final r = SmsParser.parse(
      'Rs.35,000.00 credited to your A/C ****7890 on 25-12-2026. '
      'Ref: SALARY DEC. Bal Rs.60,100.25',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(35000.00, 0.001));
    expect(r.isExpense, false);
    expect(r.merchant, 'SALARY DEC');
    expect(r.date, DateTime(2026, 12, 25));
  });

  test('ATM withdrawal with month name date', () {
    final r = SmsParser.parse(
      'Dear Customer, you have withdrawn Rs. 5,000.00 from ATM COLOMBO 07 '
      'on 18-Dec-2026 at 14:05. Balance: Rs. 22,000.00',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(5000.00, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'ATM COLOMBO 07');
    expect(r.date, DateTime(2026, 12, 18, 14, 5));
  });

  test('transfer: the fee is not the main amount', () {
    final r = SmsParser.parse(
      'Transfer of LKR 5,025.00 to J PERERA successful on 18/12/2026 '
      '15:00. Fee LKR 25.00',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(5025.00, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'J PERERA');
  });

  test('money received from a person', () {
    final r = SmsParser.parse(
      'You received Rs. 3,000.00 from K SILVA on 17/12/2026 09:15.',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(3000.00, 0.001));
    expect(r.isExpense, false);
    expect(r.merchant, 'K SILVA');
    expect(r.date, DateTime(2026, 12, 17, 9, 15));
  });

  test('"Credit Card" in the text does not make it income', () {
    final r = SmsParser.parse(
      'Purchase of Rs. 1,590.00 at NETFLIX.COM on your Credit Card '
      'ending 1234 on 17/12/26',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(1590.00, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'NETFLIX.COM');
    expect(r.date, DateTime(2026, 12, 17));
  });

  test('no date in SMS: use the time the SMS was received', () {
    final r = SmsParser.parse(
      'Payment of Rs. 4,200.00 to SLT-MOBITEL received. Thank you.',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(4200.00, 0.001));
    expect(r.isExpense, true);
    expect(r.merchant, 'SLT-MOBITEL');
    expect(r.date, received);
  });

  test('time with seconds', () {
    final r = SmsParser.parse(
      'Rs. 899.00 debited from a/c ****4417 at DIALOG AXIATA PVT LTD '
      'on 10/12/2026 11:30:12. Avl. Bal. Rs. 8,000',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(899.00, 0.001));
    expect(r.merchant, 'DIALOG AXIATA PVT LTD');
    expect(r.date, DateTime(2026, 12, 10, 11, 30, 12));
  });

  test('PM time and "at" before the time', () {
    final r = SmsParser.parse(
      'Rs 1,200.00 was spent at SPICE GARDEN CAFE COLOMBO at 7:42 PM '
      'on 18/12/2026',
      receivedAt: received,
    )!;
    expect(r.amount, closeTo(1200.00, 0.001));
    expect(r.merchant, 'SPICE GARDEN CAFE COLOMBO');
    expect(r.date, DateTime(2026, 12, 18, 19, 42));
  });

  test('OTP SMS is ignored', () {
    expect(
      SmsParser.parse('Your OTP is 482913. Do not share it with anyone.'),
      isNull,
    );
  });

  test('offer SMS is ignored', () {
    expect(
      SmsParser.parse('Get 20% off at Odel this weekend! Visit our store.'),
      isNull,
    );
  });

  test('empty SMS is ignored', () {
    expect(SmsParser.parse(''), isNull);
    expect(SmsParser.parse('   '), isNull);
  });
}
