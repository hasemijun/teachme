# TeachMe: developer guide

Android-only Flutter prototype of the TeachMe app from the capstone proposal.
Minimal UI, local SQLite database, lessons in Filipino and English.

## Run it in Android Studio

1. **New project:** File > New > New Flutter Project > Flutter. Project name
   `teachme` (the name matters: the test imports `package:teachme/...`).
   Under Platforms, tick **Android only**.
2. **Copy the files** from this folder into the new project, replacing what is there:
   - `lib/` (delete the generated `lib/` first, then copy the whole folder)
   - `test/` (all files)
   - `assets/` and `tool/` (app icon and the setup script)
   - `pubspec.yaml` and `pubspec.lock` (the exact, checked package versions)  
   (Or keep your generated `pubspec.yaml` and run
   `flutter pub add sqflite path flutter_tts crypto` instead.)
3. **Set the app name, icon and text-to-speech access.** In the project
   folder run:

   ```
   python tool/patch_android.py
   ```

   This names the app **TeachMe** on the phone (Flutter would show
   "teachme"), installs the TeachMe icon, lets narration find the phone's
   speech engine on Android 11+, and applies the security settings (no
   Android backup of the app's data, no unencrypted traffic; see
   [SECURITY.md](../SECURITY.md)). Run it again whenever `android/`
   is re-created. Without Python, do it by hand: in
   `android/app/src/main/AndroidManifest.xml` set `android:label="TeachMe"`,
   copy the folders inside `assets/icon/android/res/` into
   `android/app/src/main/res/` (replace the existing files), and add the
   TTS intent inside `<queries>`:

   ```xml
   <queries>
       <intent>
           <action android:name="android.intent.action.TTS_SERVICE" />
       </intent>
   </queries>
   ```
4. Run `flutter pub get`, pick an emulator or a USB-connected Android phone, press Run.
5. Optional check: `flutter test` verifies the lesson content is well-formed.

## Release APK (signed)

Push a version tag to build a signed release APK and publish it as a GitHub
Release (workflow `.github/workflows/release.yml`):

```
git tag v1.0.0
git push origin v1.0.0
```

Or push the current `main` to the `release` branch; the workflow then
creates the tag `v<version>` itself:

```
git push origin main:release
```

Set the version in `pubspec.yaml` first (`version: 1.0.0+1`; raise the number
after `+` for every release). The workflow needs four repository secrets,
listed at the top of `release.yml`. The release key must stay the same for
every release, or phones will refuse to install the update over the old app.

## Build an APK for testing

**On your computer** (after the setup above): in the project folder run

```
flutter build apk --debug
```

The file is `build/app/outputs/flutter-apk/app-debug.apk`. Copy it to the phone
(USB, Drive, Messenger) and open it; allow "install unknown apps" when asked.
You can also plug the phone in and press Run: that installs the app directly.

**Without installing anything (GitHub Actions):** push this folder to a GitHub
repository on the `main` branch. The workflow in `.github/workflows/build-apk.yml`
creates the Android project, sets the app name and icon, and builds the APK. Download
it from the repository's Actions tab: open the latest run, then **Artifacts >
teachme-debug-apk**. If the run fails, the log shows the exact compile error.

## What is in the prototype

| Proposal feature | In this prototype |
|---|---|
| Register, login, profile | Name + 4-digit PIN, stored locally as a salted hash. The account locks for a while after 5 wrong PINs; changing the PIN needs the current one. Profile screen edits name/PIN, resets progress, logs out. See [SECURITY.md](../SECURITY.md) |
| Guest profile | “Magpatuloy bilang Bisita / Continue as Guest” on the login screen: no name or PIN. Progress is saved while signed in as guest, erased on logout (with a warning). The guest can create an account from the Profile screen and keep the progress |
| Display size (UI scale) | Profile > “Laki ng Display / Display Size”: − / + buttons (60% to 130% in 5% steps) and an “Automatic” switch. Scales text, icons, spacing and buttons together. Automatic (the default) picks the size from the screen: **75% on phones**, 90% on small tablets (600 dp+), 100% on large tablets (840 dp+). The choice is remembered |
| Language toggle | Filipino / English. Buttons on the login screen and Profile, and a language button in the top bar of the main screens. Lessons, practice, FAQ, messages and narration all switch; the choice is remembered |
| Home screen | Greeting with date, orange summary card (percent done, practices done, average practice score), topic tabs, grid of lesson tiles; the lesson to continue is highlighted in blue |
| Beginner lessons + online safety lessons | 2 modules, 8 lessons, 4-5 steps each, in Filipino and English |
| Walkthroughs with replay / pause / repeat | Step-by-step screens with icons; Pakinggan / I-pause, back/next, "Ulitin mula sa simula" |
| Audio narration | `flutter_tts`, in the selected language (Filipino or English voice if the phone has one) |
| Hands-on practice (replaces the text quiz) | At the end of every lesson, “Magsanay sa Cellphone / Practice on the Phone” opens a **pretend phone inside the app**: home screen with widgets, app icons and the Back / Home / Recents buttons, plus working mock apps (Phone with keypad and calls, Messages with keyboard, Camera, Gallery, Settings > Wi-Fi, Internet, a fictional bank app). The learner follows 4 to 7 steps per lesson, e.g. dial a number and end the call, connect to Wi-Fi, report a scam text, refuse to read out an OTP. **Tulong / Hint** puts an orange ring on what to tap; wrong moves (tapping a scam link, paying for a “prize”) show a short explanation. Nothing real is called, texted or paid. Score = steps done without a hint or mistake; the best score is saved |
| Progress tracking | Resume at last step, completed lessons, best practice score |
| Help / FAQ | Expandable list |

## Look and feel

The interface uses rounded tiles and a bottom navigation bar (Home, Progress,
Help, Profile).

| Color | Hex | Used for |
|---|---|---|
| Off-white | `#e8d8c9` | Page background |
| Slate blue | `#4b607f` | Main buttons, the lesson to continue, selected tab, correct answers |
| Orange | `#f3701e` | Summary card, progress bars, finished badges, wrong answers |

All colors are in `lib/theme.dart`. Text on orange is always dark, because
white on orange is too hard to read.

**The pretend phone** (`lib/practice/`) deliberately does *not* use this
palette: it imitates a real phone (green to call, red to hang up) so what
people practice looks like what they will see. It is generic: no brand
logos, and the bank (“Bangko Bayan”), numbers and contacts are made up.

| File | What it is |
|---|---|
| `practice/sim.dart` | State of the pretend phone; every tap reports an event such as `open:phone` or `msg:link:scam` |
| `practice/sim_view.dart` | How the phone looks: home screen, apps, call screen, keyboard |
| `practice/scenarios.dart` | The steps for each lesson: instruction, the event that completes it, hint target, mistakes |
| `practice/session.dart` | Runs a scenario: checks steps, hints, mistakes, score |
| `screens/practice_screen.dart` | The screen around it: instruction card, Hint, Listen, results |

**Display size.** The whole interface is scaled in `lib/ui_scale.dart`
(wired up through `MaterialApp.builder`). The screen designs use large
sizes; on phones the app shows them at 75% by default. Change the automatic
rule in `autoScaleFor()`. Sizes above what fits are limited so the layout
never gets narrower than 320 dp.

Needs Flutter 3.27 or newer.

## App icon

![TeachMe icon](../assets/icon/icon_512.png)

An off-white phone with a check mark and an orange graduation cap, on the
app's slate-blue background. The artwork is in `tool/make_icon.py`; the
Android launcher files (all screen densities, plus the adaptive icon for
Android 8+) are in `assets/icon/android/res/`. To change the icon, edit
`tool/make_icon.py`, then run `python3 tool/make_icon.py assets/icon` and
`node tool/render_icons.js assets/icon` (needs Playwright), then
`python tool/patch_android.py`.

## Differences from the proposal

- **Local database instead of Firebase.** Accounts, lessons and progress live in
  SQLite on the phone, so no internet is needed and progress does **not** follow
  the user to another phone.
- **Practice is on a pretend phone** inside the app, not on the phone's real
  apps; the lesson walkthroughs are icon-based, not screenshots or video.
- **Security** is covered in [SECURITY.md](../SECURITY.md), including its
  honest limits (a 4-digit PIN is weak by nature; the database is not
  encrypted).

## Upgrading from an earlier build

The database is now version 4. On first launch the app upgrades it in place,
keeping accounts and lesson progress. Version 3 rebuilt the lesson table (the
old quiz questions are gone) and cleared old quiz scores, which used a
different scale. Version 4 added the login lockout. Old PINs keep working and
are re-saved with the new salted hash at each user's next login.

## Editing lessons

Lesson walkthroughs are in `lib/content.dart`. Each step has a `fil:` and
an `en:` version; fill in both. After editing, increase `kContentVersion`;
the app re-seeds the lessons on next launch and keeps accounts and progress.
Screen text is written next to where it is used as `s.t('Filipino', 'English')`.

Each lesson's practice is in `lib/practice/scenarios.dart`, keyed by lesson
id. A step names the event that completes it (e.g. `dial:09171234567`), what
to highlight for a hint, and any wrong moves with their explanation. A new
lesson needs a scenario too: `flutter test` checks that every lesson has one,
and `test/practice_test.dart` plays each practice from start to finish.

## Filipino and English voices

English narration uses the phone's English voice (installed on almost every
Android phone).

Narration needs a Filipino voice on the phone: Settings > System > Languages >
Text-to-speech output > Google Text-to-speech Engine > install **Filipino**. If
none is installed, the default voice reads the text, and the "Pakinggan"
walkthrough still advances on a timer.
