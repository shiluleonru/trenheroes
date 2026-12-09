/// The only Google Workspace domain allowed to use TrenHeroes.
///
/// This client-side check is a convenience. The real enforcement is
/// server-side: Auth blocking functions (firebase/functions) and
/// Firestore rules (firebase/firestore.rules).
const allowedDomain = 'trenser.com';

bool isTrenserEmail(String? email) {
  if (email == null) return false;
  final normalized = email.trim().toLowerCase();
  final at = normalized.lastIndexOf('@');
  if (at <= 0) return false;
  return normalized.substring(at + 1) == allowedDomain;
}
