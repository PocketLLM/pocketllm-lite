# Reproducible builds

## What was measured (2026-11-26)

Two release builds of the same commit, each after `flutter clean` and `flutter pub get`, on one Windows machine and one directory:

```
flutter build apk --release --target-platform android-arm64
```

- All 914 files inside the APK had identical contents (same size and CRC), including the Dart code, the native llama.cpp libraries and every resource.
- The two APK files were **not** byte-identical (different SHA-256 of the whole file). The difference is outside the zip entries; the likely cause is the signing block, but that was not examined.

So the build output is stable for a given machine, but that is a weaker claim than "reproducible":

- Only one machine and one path were tried. Different machines, operating systems or checkout paths were **not** tested.
- Only the arm64 build was compared.
- The llama.cpp native libraries are downloaded from the `llamadart` release assets during the build, with no checksum pinned by this project. If that upstream asset changes, the output changes.

## How to repeat the check

```bash
flutter clean && flutter pub get
flutter build apk --release --target-platform android-arm64
cp build/app/outputs/flutter-apk/app-release.apk A.apk
# repeat for B.apk, then compare the entries, not the file:
python - <<'PY'
import zipfile
a, b = zipfile.ZipFile("A.apk"), zipfile.ZipFile("B.apk")
key = lambda z: {i.filename: (i.CRC, i.file_size) for i in z.infolist()}
print("identical entries:", key(a) == key(b))
PY
```

## What F-Droid would still need

- Native libraries built from source (or vendored with a pinned checksum) instead of downloaded at build time.
- A replacement for Google ML Kit OCR, which is proprietary.
- A signing setup that lets F-Droid sign, or a published signature they can verify.
