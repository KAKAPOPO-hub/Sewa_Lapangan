import 'package:flutter/material.dart';

enum SocialProvider { google, x }

class SocialLoginButton extends StatelessWidget {
  const SocialLoginButton({
    super.key,
    required this.provider,
    required this.onPressed,
  });

  final SocialProvider provider;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isGoogle = provider == SocialProvider.google;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF202522),
        side: const BorderSide(color: Color(0xFFE0E5E1)),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isGoogle ? 'G' : 'X',
            style: TextStyle(
              color: isGoogle ? const Color(0xFF4285F4) : Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Text(isGoogle ? 'Google' : 'X'),
        ],
      ),
    );
  }
}
