String formatPrice(int value) {
  final digits = value.abs().toString();
  final formatted = StringBuffer();

  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      formatted.write(',');
    }
    formatted.write(digits[index]);
  }

  return value < 0 ? '-$formatted' : formatted.toString();
}
