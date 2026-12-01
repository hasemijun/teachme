# Security

TeachMe is an **offline Android app**. Accounts, lessons and progress live in
a SQLite database inside the app's private storage on the phone. There is
no server, no API, no website and no email, and the release build does not
even request Internet permission (Flutter adds it only to debug builds).

So the main risks are on the device itself: someone guessing a PIN, someone
using an unlocked phone, or the database being copied off the phone. This
page goes through the common 12-point checklist for AI-built apps
(based on the OWASP Top 10 and OWASP API Security Top 10) and says what
applies and what is done.

## The checklist

| # | Check | Status in TeachMe |
|---|---|---|
| 1 | **Secrets** | ✅ No API keys, tokens or passwords in the code or git history (checked). `.gitignore` blocks signing keys (`*.jks`, `*.keystore`, `key.properties`), `local.properties` and `.env` files. The only "password" in the code is the pretend phone's practice Wi-Fi password, made up on purpose. |
| 2 | **Database permissions** | ✅ Applies as *who can reach the data*. The database is in Android's app-private storage. Android backup and device-to-device transfer are **turned off**, so it cannot be pulled off the phone that way (`allowBackup="false"`, `fullBackupContent="false"`, `data_extraction_rules.xml`, set by `tool/patch_android.py`). There is no remote database, so row-level security does not apply. |
| 3 | **Auth on every action** | ✅ Every progress read and write is scoped to the signed-in user's id. Changing the PIN requires the **current PIN**, so someone holding an unlocked phone cannot take over the account. The guest profile cannot be logged into. There are no API routes or server actions. |
| 4 | **Rate limits** | ✅ Applies as login throttling: after **5 wrong PINs** the account locks for 1 minute, then 2, 4, 8, 16, up to 30 minutes. A correct PIN does not unlock it early, and other accounts are not affected. There is no network, so IP-based limits do not apply. |
| 5 | **Input validation** | ✅ Checked in the database layer, not only on screen: the PIN must be exactly 4 digits, and a name must be 1 to 40 characters with no hidden control or right-to-left characters (which could make two names look the same). All database queries use parameters (`?`), never string building, so there is no SQL injection. |
| 6 | **XSS** | ➖ Not applicable: there is no web view or HTML. All text, including the pretend phone's fake links, is drawn as plain Flutter text and nothing is ever opened. |
| 7 | **File uploads** | ➖ Not applicable: the app has no uploads. The camera in the practice is pretend and takes no real photos. |
| 8 | **Email abuse** | ➖ Not applicable: the app sends no email or texts. Practice calls and messages are pretend. |
| 9 | **Logins** | ✅ PINs are stored as **salted PBKDF2-HMAC-SHA256 with 100,000 rounds** (`lib/pin_hash.dart`, checked against the RFC 7914 test vectors), never as the PIN itself. Comparison takes the same time whether or not it matches, and an unknown name gets the same message and delay as a wrong PIN. Old unsalted hashes are upgraded at the next login. Log Out ends the session, and logging out of a guest profile erases its data. MFA and cookies do not apply to an offline app. |
| 10 | **Security headers** | ✅ The Android equivalent: `usesCleartextTraffic="false"` blocks unencrypted network traffic. No web pages are served, so there are no HTTP headers to set. |
| 11 | **Dependencies** | ✅ Four runtime packages (`sqflite`, `path`, `flutter_tts`, `crypto`), each confirmed real on pub.dev with a verified publisher and **no security advisories**. `pubspec.lock` is committed with content hashes, and CI installs with `--enforce-lockfile`, so a changed or substituted package fails the build. Dependabot opens weekly update pull requests for packages and GitHub Actions. |
| 12 | **Old systems** | ✅ Database upgrades from every earlier version are tested and keep accounts and progress. Nothing else is deployed. |

Also in CI (`.github/workflows/build-apk.yml`): the workflow has read-only
repository access, Flutter is pinned to the version the lockfile was made
with, and tests and analysis must pass before an APK is built.

## Honest limits

- **A 4-digit PIN is weak by nature.** There are only 10,000 possible PINs.
  The lockout stops guessing in the app, and the slow hash makes guessing from
  a copied database take hours instead of seconds, but it cannot make a
  4-digit PIN strong. Keeping the database on the phone (backup off) matters
  most. For a real release, consider 6-digit PINs and Android's screen lock
  or fingerprint prompt.
- **The database is not encrypted.** On a rooted phone, someone with the
  phone can read names and progress (not PINs). Encrypting it, for example
  with SQLCipher and a key in the Android Keystore, is a possible next step.
- **No backup also means no transfer.** Progress does not move to a new phone.
  That is the trade-off for keeping the data on the device.
- **Debug builds are for testing only.** Release builds need your own signing
  key, kept outside the repository.

## Tests

`flutter test` runs, among others:

- `test/auth_test.dart`: salted hashes, the lockout and its timing, the same
  message for unknown names and wrong PINs, old-hash upgrades, PIN change
  needing the current PIN, name checks, and that the guest profile cannot be
  logged into.
- `test/pin_hash_test.dart`: PBKDF2 against the RFC 7914 test vectors.

## Reporting a problem

Please report security problems privately to the project owner rather than
in a public issue.
