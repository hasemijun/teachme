"""Finishes the Android project that `flutter create` generates.

1. App name: shows "TeachMe" under the icon (flutter create uses the
   lowercase project name, "teachme").
2. App icon: copies the TeachMe launcher icons from assets/icon/android/res
   over Flutter's default icon.
3. Text-to-speech: Android 11+ hides other apps unless they are declared,
   so flutter_tts needs a <queries> entry to find the speech engine.
4. Security: no Android backup or device-to-device transfer of the app's
   data (the database holds names and PIN hashes), and no unencrypted
   network traffic. See SECURITY.md.
5. Release signing: release builds are signed with the key described in
   android/key.properties when that file exists (the release workflow
   creates it from GitHub secrets); otherwise Flutter's debug key is used.

Run from the project root after `flutter create --platforms=android .`
It is safe to run more than once.
"""
import pathlib
import re
import shutil

APP_NAME = "TeachMe"
manifest = pathlib.Path("android/app/src/main/AndroidManifest.xml")
# Resource folders copied into the Android project.
resource_roots = [pathlib.Path("assets/icon/android/res"), pathlib.Path("assets/android/res")]
res = pathlib.Path("android/app/src/main/res")

if not manifest.exists():
    raise SystemExit(
        "android/ not found. Run first: "
        "flutter create --platforms=android --project-name teachme "
        "--org com.teachme.app ."
    )

text = manifest.read_text(encoding="utf-8")

# 1. app name
text, n = re.subn(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text, count=1)
if n == 0:
    text = text.replace("<application", f'<application\n        android:label="{APP_NAME}"', 1)

# 2. icon attributes (the image files are copied below)
if 'android:icon="' in text:
    text = re.sub(r'android:icon="[^"]*"', 'android:icon="@mipmap/ic_launcher"', text, count=1)
else:
    text = text.replace("<application", '<application\n        android:icon="@mipmap/ic_launcher"', 1)
if "android:roundIcon=" not in text:
    text = text.replace(
        'android:icon="@mipmap/ic_launcher"',
        'android:icon="@mipmap/ic_launcher"\n        android:roundIcon="@mipmap/ic_launcher_round"',
        1,
    )

# 3. text-to-speech visibility
if "TTS_SERVICE" not in text:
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

# 4. security attributes on <application>
SECURE_ATTRS = {
    "android:allowBackup": "false",
    "android:fullBackupContent": "false",
    "android:dataExtractionRules": "@xml/data_extraction_rules",
    "android:usesCleartextTraffic": "false",
}
for attr, value in SECURE_ATTRS.items():
    pattern = re.escape(attr) + r'="[^"]*"'
    if re.search(pattern, text):
        text = re.sub(pattern, f'{attr}="{value}"', text, count=1)
    else:
        text = text.replace("<application", f'<application\n        {attr}="{value}"', 1)

manifest.write_text(text, encoding="utf-8")

copied = 0
for root in resource_roots:
    for f in root.rglob("*"):
        if f.is_file():
            dest = res / f.relative_to(root)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, dest)
            copied += 1

# 5. release signing (Kotlin build script, Flutter 3.29+)
gradle = pathlib.Path("android/app/build.gradle.kts")
SIGNING_MARK = "// TeachMe release signing"
if gradle.exists() and SIGNING_MARK not in gradle.read_text(encoding="utf-8"):
    g = gradle.read_text(encoding="utf-8")
    g = "import java.io.FileInputStream\nimport java.util.Properties\n\n" + g
    g = g.replace(
        "\nandroid {",
        f"""
{SIGNING_MARK}: android/key.properties holds storeFile, storePassword,
// keyAlias and keyPassword. It is never committed (see .gitignore).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {{
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}}

android {{
    signingConfigs {{
        create("release") {{
            if (keystorePropertiesFile.exists()) {{
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }}
        }}
    }}
""",
        1,
    )
    g = g.replace(
        'signingConfig = signingConfigs.getByName("debug")',
        'signingConfig = if (keystorePropertiesFile.exists()) '
        'signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
        1,
    )
    gradle.write_text(g, encoding="utf-8")
    print("build.gradle.kts: release signing from android/key.properties")
elif not gradle.exists():
    print("Note: android/app/build.gradle.kts not found (older Flutter?); "
          "release signing not configured.")

print(f"AndroidManifest.xml: label={APP_NAME}, icon, TTS query, no backup, no cleartext")
print(f"Copied {copied} resource files into {res}")
