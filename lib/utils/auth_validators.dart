/// Shared auth validation helpers.
String? validateEmail(String? rawEmail) {
  final email = (rawEmail ?? '').trim();
  if (email.isEmpty) {
    return 'Please enter your email.';
  }
  if (email.contains(RegExp(r'\s'))) {
    return 'Please enter a valid email address.';
  }
  final atIndex = email.indexOf('@');
  if (atIndex <= 0 || atIndex != email.lastIndexOf('@')) {
    return 'Please enter a valid email address.';
  }
  final domain = email.substring(atIndex + 1);
  final dotIndex = domain.indexOf('.');
  if (domain.isEmpty || dotIndex <= 0 || domain.endsWith('.')) {
    return 'Please enter a valid email address.';
  }
  return null;
}
