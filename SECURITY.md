# Security Architecture & Threat Model — Tsigo

Tsigo is designed with **pragmatic defense-in-depth**: strong protection for user accounts and personal habit data without introducing friction into daily usage.

## 1. Authentication & Account Protection
- **OAuth 2.0 (`AuthFlowType.pkce` on native mobile, `AuthFlowType.implicit` on Web PWA):** Google Sign-In delegates authentication to Google's official identity provider; Tsigo never sees or stores Google passwords. Native Android/iOS builds use PKCE, while the Web PWA intentionally uses the implicit flow over HTTPS (paired with strict `Referrer-Policy` and immediate URL-fragment scrubbing by Supabase) because iOS isolates `localStorage` across installed PWAs, Safari, and Chrome—which breaks PKCE `code_verifier` exchange when users open password-recovery links from Gmail into another browser on the free Supabase email template.
- **Strong Password Policy (Email Sign-Up):** Client-side evaluation (`PasswordPolicy`) enforces a minimum of 10 characters with mixed case and digits/symbols (or 16+ character passphrases) and rejects common weak passwords. Passwords are hashed server-side by Supabase Auth (`bcrypt`).
- **Optional 2FA (TOTP):** Users can enable Time-based One-Time Password (TOTP) multi-factor authentication under **Settings → Advanced security** using Apple Passwords, Google Authenticator, or any RFC-6238 authenticator app.
- **Self-Service Account Deletion:** Authenticated users can permanently delete their account and cascaded cloud data via a hardened `SECURITY DEFINER` RPC (`public.delete_own_account` in [`supabase/migrations/20261222_002_delete_own_account.sql`](supabase/migrations/20261222_002_delete_own_account.sql)) that operates exclusively on `auth.uid()`.

## 2. Database Isolation (OWASP API1 / IDOR Mitigation)
- **PostgreSQL Row Level Security (RLS):** Every table (`public.habits`, `public.habit_completions`) has RLS enabled in [`supabase/migrations/20261216_001_initial_schema.sql`](supabase/migrations/20261216_001_initial_schema.sql).
- Policies enforce `auth.uid() = user_id` on `SELECT`, `INSERT`, `UPDATE`, and `DELETE`, and verify habit ownership before inserting completions. Even if a client request is tampered with, users cannot read or modify another user's records.

## 3. Least-Privilege Google Calendar Integration
- **Zero Stored Google Calendar Tokens:** Habit scheduling uses official Google Calendar template links (`https://calendar.google.com/calendar/render?...`) with RFC-5545 `RRULE` recurrence and portable `.ics` export.
- Because Tsigo never requests broad Google OAuth scopes or persists Google Calendar tokens, a compromised local device cannot be abused to read Gmail, Drive, or Calendar history.

## 4. Transport, Web Hardening & Secret Hygiene
- **Secret Hygiene:** Supabase credentials are injected at build time via `--dart-define` / `--dart-define-from-file=env.json`. Local `env.json` is listed in `.gitignore` and never committed.
- **HTTP Security Headers ([`vercel.json`](vercel.json)):** Web PWA deployments enforce `Strict-Transport-Security` (HSTS), `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY` (anti-clickjacking), `Referrer-Policy`, and restrictive `Permissions-Policy`.

## Reporting a Vulnerability
If you discover a security issue in Tsigo, please open a private security advisory on GitHub rather than filing a public issue.
