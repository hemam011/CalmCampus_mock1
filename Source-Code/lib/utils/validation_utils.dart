abstract final class ValidationUtils {
  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your email address';
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(text)) return 'Enter a valid email address';
    return null;
  }

  static String? signInPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Enter your password';
    if (text.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Enter your password';
    if (text.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(text)) return 'Password must include a letter';
    if (!RegExp(r'[0-9]').hasMatch(text)) return 'Password must include a number';
    return null;
  }

  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your name';
    if (text.length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  static String? counsellingMessage(String? value) {
    final text = (value ?? '').trim();
    if (text.length < 10) return 'Please share at least 10 characters so a counsellor can support you';
    if (text.length > 2000) return 'Please keep your message under 2000 characters';
    return null;
  }

  static String authError(Object error) {
    final message = error.toString().replaceFirst('FirebaseAuthException(', '').replaceFirst(')', '');
    if (message.contains('weak-password')) return 'Password is too weak. Use 8+ characters with letters and numbers.';
    if (message.contains('email-already-in-use')) return 'This email is already registered. Try signing in instead.';
    if (message.contains('invalid-email')) return 'Please enter a valid email address.';
    if (message.contains('user-not-found')) return 'No account found for this email.';
    if (message.contains('wrong-password') || message.contains('invalid-credential')) return 'Incorrect email or password.';
    if (message.contains('too-many-requests')) return 'Too many attempts. Please try again later.';
    if (message.contains('network-request-failed')) return 'Network error. Check your connection and try again.';
    return 'Could not continue: $message';
  }
}
