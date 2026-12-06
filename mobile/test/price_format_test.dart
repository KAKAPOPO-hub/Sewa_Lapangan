import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/price_format.dart';

void main() {
  test('formats prices with comma thousands separators', () {
    expect(formatPrice(30000), '30,000');
    expect(formatPrice(1250000), '1,250,000');
    expect(formatPrice(500), '500');
    expect(formatPrice(-30000), '-30,000');
  });
}
