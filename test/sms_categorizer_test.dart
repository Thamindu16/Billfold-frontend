import 'package:flutter_test/flutter_test.dart';
import 'package:billfold/core/sms/sms_parser.dart';
import 'package:billfold/core/sms/sms_categorizer.dart';

String? cat(String sms) {
  final t = SmsParser.parse(sms);
  return t == null ? null : SmsCategorizer.categorize(t);
}

void main() {
  test('supermarket is Food', () {
    expect(
      cat(
        'Rs. 2,500.00 debited from your a/c at KEELLS on 17/12/2026. Avl bal Rs. 40,000.00',
      ),
      'Food',
    );
  });

  test('salary credit is Salary', () {
    expect(
      cat(
        'Rs. 50,000.00 credited to your a/c. Salary from ABC COMPANY on 18/12/2026.',
      ),
      'Salary',
    );
  });

  test('ATM withdrawal is Cash', () {
    expect(
      cat('Rs. 5,000.00 withdrawn from your a/c at ATM on 17/12/2026.'),
      'Cash',
    );
  });

  test('unknown shop is Uncategorized', () {
    expect(
      cat('Rs. 1,000.00 debited from your a/c at XYZ TRADERS on 17/12/2026.'),
      'Uncategorized',
    );
  });
}
