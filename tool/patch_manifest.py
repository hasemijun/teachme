"""Adds the text-to-speech <queries> entry to the generated AndroidManifest.xml.

Android 11+ hides other apps from your app unless they are declared here, so
without this flutter_tts cannot find the phone's speech engine.

Run from the project root after `flutter create --platforms=android .`
"""
import pathlib
import sys

path = pathlib.Path("android/app/src/main/AndroidManifest.xml")
text = path.read_text(encoding="utf-8")

if "TTS_SERVICE" in text:
    print("AndroidManifest.xml already has the TTS entry")
    sys.exit(0)

intent = (
    "<intent>\n"
    '            <action android:name="android.intent.action.TTS_SERVICE" />\n'
    "        </intent>"
)

if "<queries>" in text:
    text = text.replace("<queries>", "<queries>\n        " + intent, 1)
else:
    text = text.replace(
        "<application",
        "<queries>\n        " + intent + "\n    </queries>\n    <application",
        1,
    )

path.write_text(text, encoding="utf-8")
print("Patched AndroidManifest.xml")
