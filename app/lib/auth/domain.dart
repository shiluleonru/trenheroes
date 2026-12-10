/// Trenser's Google Workspace domain. Accounts on it are let in without
/// being on the approved list, so nobody is locked out while players move to
/// personal Google accounts. Firestore rules (firebase/firestore.rules) do
/// the real enforcement; these checks only shape the UI.
const allowedDomain = 'trenser.com';

bool isTrenserEmail(String? email) {
  if (email == null) return false;
  final normalized = email.trim().toLowerCase();
  final at = normalized.lastIndexOf('@');
  if (at <= 0) return false;
  return normalized.substring(at + 1) == allowedDomain;
}

/// Lowercases and trims an email typed by an admin. Returns null when it
/// doesn't look like an email (same shape the Firestore rules accept).
String? normalizeEmail(String? input) {
  if (input == null) return null;
  final email = input.trim().toLowerCase();
  return RegExp(r'^[^@\s]+@[^@\s]+\.[a-z]+$').hasMatch(email) ? email : null;
}
