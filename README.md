<p align="center">
  <img src="assets/icon/icon_512.png" alt="TeachMe app icon" width="120">
</p>

<h1 align="center">TeachMe</h1>

<p align="center">
  <b>Learn to use your smartphone, one step at a time.</b><br>
  A gentle, bilingual Android app that teaches older Filipinos the basics of
  their phone and how to stay safe from scams online.
</p>

---

## What it is

Many older adults get a smartphone from their family but are never really
shown how to use it, and they are a favorite target of text and phone
scams. TeachMe teaches them at their own pace, in **Filipino or English**,
with large text, big buttons, spoken instructions and plenty of practice.

Nothing needs to be set up: no internet, no email and no real account are
required. Everything stays on the phone.

## Lessons

**Phone basics**
- Making and answering calls
- Sending a text message
- Taking a photo and finding it in the Gallery
- Connecting to Wi-Fi

**Staying safe online**
- Spotting fake messages
- Suspicious links
- Online ads and "too good to be true" offers
- OTPs, passwords and fake account alerts

Each lesson is a short, step-by-step walkthrough with a picture for every
step. Tap **Pakinggan / Listen** and the phone reads it aloud. Lessons
remember where you stopped, so you can come back any time.

## Practice on a pretend phone

<p align="center">
  <img src="docs/practice-phone.png" alt="Practice screens on the pretend phone" width="820">
</p>

Instead of a written quiz, every lesson ends with **hands-on practice on a
pretend phone inside the app**. It has a home screen, app icons, and the
Back / Home / Recents buttons, just like a real phone. Learners really do
the steps: dial a number and end the call, type and send a text, take a
photo, connect to Wi-Fi, report a scam message, close a fake prize ad, and
hang up on a caller asking for their OTP.

- **Tulong / Hint** puts a glowing ring around what to tap next.
- A wrong move, like tapping a scam link, gets a short, kind explanation
  instead of a penalty screen.
- **Nothing real happens.** No call is made, no text is sent and nothing is
  paid. It is a safe place to make mistakes.

The score counts the steps done without help, and the best score for each
lesson is shown on the Progress screen.

## Made for older eyes and hands

<p align="center">
  <img src="docs/display-size-75.png" alt="Home screen at 100% and 75%, the Display Size setting, and a lesson" width="820">
</p>

- **Large text and buttons**, with a warm, calm color scheme
- **Display size setting**: make everything bigger or smaller with − and +.
  The default size is picked automatically for the phone's screen.
- **Filipino and English**: switch any time with one tap. Lessons, practice,
  help and spoken narration all follow.
- **Spoken narration** for every step and practice instruction
- **Help / FAQ** screen with simple answers

## Accounts, guests and privacy

- Sign in with just a **name and a 4-digit PIN**, or tap **Continue as Guest**
  to start right away without an account. A guest can turn their progress
  into an account later.
- Each person on a shared phone has their own progress.
- **Private by design.** The app works fully offline and sends nothing
  anywhere. Data is kept only on the phone, PINs are stored as salted
  hashes, and the account locks for a while after repeated wrong PINs. See
  [SECURITY.md](SECURITY.md).

## Download

Get the latest signed APK from the
[**Releases**](../../releases/latest) page, open it on an Android phone
(Android 7.0 or newer), and allow "install unknown apps" if asked.

## About the project

TeachMe is a capstone prototype built with Flutter for Android, with a local
SQLite database. It is based on a proposal for a smartphone literacy app for
older Filipino individuals.

- [Developer guide](docs/DEVELOPMENT.md): building, testing, editing lessons
- [Security](SECURITY.md): what is protected and the honest limits
- [Database diagram](docs/database-erd.png) ([Word version](docs/TeachMe-Database-ERD.docx))
