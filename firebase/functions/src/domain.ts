/** The only Google Workspace domain allowed to use TrenHeroes. */
export const ALLOWED_DOMAIN = "trenser.com";

export function isTrenserEmail(email: string | null | undefined): boolean {
  if (!email) return false;
  const normalized = email.trim().toLowerCase();
  const at = normalized.lastIndexOf("@");
  if (at <= 0) return false;
  return normalized.slice(at + 1) === ALLOWED_DOMAIN;
}

export interface SignInAttempt {
  email?: string | null;
  emailVerified?: boolean;
  providerId?: string | null;
}

/** Returns why the attempt is refused, or null when it is allowed. */
export function rejectionReason(a: SignInAttempt): string | null {
  if (a.providerId !== "google.com") {
    return "Sign in with your Trenser Google account.";
  }
  if (!isTrenserEmail(a.email)) {
    return `Only @${ALLOWED_DOMAIN} accounts can use TrenHeroes.`;
  }
  if (a.emailVerified === false) {
    return "Your Google account email is not verified.";
  }
  return null;
}
