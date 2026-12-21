# Atelier Android: release gate and update QA

The old test build and the stable build are two different installed apps. The first
transition must use the game's settings → «Перенос сохранения». Later stable
builds must be ordinary Android app updates, not a series of new apps.

## Gate the exact APK, not the export preset

Run with Android SDK Build Tools 35 or newer and the **approved public SHA-256
signing-certificate fingerprint**. Do not copy the candidate's fingerprint as
your expected value; store the approved pin separately with the release identity.
The gate neither asks for nor handles signing secrets.

```sh
python3 tools/verify_android_update.py \
  --tools "$ANDROID_SDK_ROOT/build-tools/35.0.0" \
  --cert-sha256 "$APPROVED_PUBLIC_CERT_SHA256" \
  --version-code 100 \
  --preview Atelier-57-Live-Studio-OpenGLES.apk \
  Atelier-Android-100.apk
```

Include the previous **published stable APK**, not the old preview, on every
subsequent build:

```sh
python3 tools/verify_android_update.py \
  --tools "$ANDROID_SDK_ROOT/build-tools/35.0.0" \
  --cert-sha256 "$APPROVED_PUBLIC_CERT_SHA256" \
  --version-code 101 \
  --baseline Atelier-Android-100.apk \
  Atelier-Android-101.apk
```

Baseline and candidate must share the exact production application ID and single
pinned certificate. The project requires **strictly** higher versionCode even
where Android accepts a same-code replacement. Use the actual signed standalone
APK and publish matching SHA-256. SDK defaults (26 minimum, 35 target), launcher,
label, original renderer declaration, dual ARM ABIs and 16 KiB ARM64 binary
alignment are release decisions, not inferred from the file name. If a later
release intentionally changes one of these, update the expected policy first.
Inspected test APKs use a **test-only** package ID + certificate; tag and
distribute neither them nor the test's synthetic saves.

## Runtime cases (prefer Android 15/16 plus an API 26–28 device if available)

Use a fresh dedicated Android emulator or a dedicated tester device with no
personal profile. For emulator, choose a Google APIs x86_64 image supporting
ARM64 translation (check its actual ABI list) or the matching ARM64 image on an
ARM64 host. Use graphics acceleration if possible. Test-only QA pair mirrors
release exports, but does not attest production signing or physical Android GPU
performance. No uninstall, cache/data erase or downgrade flag between A and B.

### A — One-time migration from the Live Studio preview

1. Install the exact public preview APK. Verify package ID
   `com.bloggerlife.atelier.sound57.livestudio`.
2. From the actual app create a **synthetic** profile, play until it has distinct
   cash/avatar/channel/episode/draft data, and ensure the title offers
   «Продолжить». Log only a synthetic non-secret marker, never the transfer code.
3. In preview settings → «Перенос сохранения» → «Скопировать код». Do **not**
   delete, clear, or overwrite the preview. Keep a private local backup in case
   the clipboard disappears.
4. Install stable A as a second app; verify both IDs are installed. Open stable
   A from the launcher, use settings → «Перенос сохранения» →
   «Вставить из буфера» → «Проверить код» → «Импортировать». Confirm the summary
   matches before import. Empty stable must offer import, not replace.
5. Verify the app returns to title; use «Продолжить» and verify avatar, exact
   balance and known studio progress. Force stop and launch again; repeat.
   Also reopen preview and verify its original progress still exists. Do not
   suggest deleting preview until the user has checked successful stable reload
   and their backup copy.
6. Negative paths on the test profile: malformed code changes nothing; back
   from preview changes nothing; occupied destination requires explicitly
   «Заменить прогресс» and exposes backup; changing clipboard after verification
   does not alter the already-inspected copy.

### B — Stable A → stable B, no transfer code

1. Keep the stable A profile. Change one synthetic marker on A after initial
   import, leave an episode/draft state, close the app and confirm that it
   relaunches with this exact live progress.
2. Run the signed-pair static gate above. Record ABI/API/page size and stable's
   Android package, UID, `firstInstallTime`, `lastUpdateTime` and version.
   Use `adb -s "$SERIAL" shell dumpsys package "$STABLE_ID"` and restrict any
   captured output to this test package.
3. Install B over A **without** manually uninstalling or clearing anything:
   `adb -s "$SERIAL" install -r "$APK_B"`. For a physical tester, tap the new
   APK and choose Update. Confirm Android reports install success; verify same
   package, UID and firstInstallTime, higher versionCode and changed lastUpdateTime.
4. Launch B via its launcher intent. No import, paste, fresh profile or recovery
   should be needed. «Продолжить» must restore **the changed A marker**, balance,
   appearance, analytics/episodes, active draft and previously selected focus.
   Touch-scroll PC and phone; background/foreground or force-stop/relaunch and
   verify progress remains.
5. Negative, test-only device: attempt to install A over B **without** `-d`;
   expected version downgrade rejection with B still installed. If you have a
   test-only APK of the same ID with an unrelated certificate and higher code,
   expected Android signature rejection. Never try these on the owner's installed
   stable build or adjust its package/allowlist.

Example scoped device commands:

```sh
adb devices -l
adb -s "$SERIAL" shell getprop ro.build.version.sdk
adb -s "$SERIAL" shell getprop ro.product.cpu.abilist
adb -s "$SERIAL" shell getconf PAGE_SIZE
adb -s "$SERIAL" shell pm list packages | grep -F 'com.bloggerlife.atelier.'
adb -s "$SERIAL" shell cmd package resolve-activity --brief "$STABLE_ID"
adb -s "$SERIAL" shell am start -n "$STABLE_ID/com.godot.game.GodotApp"
```

### Report each test class separately

Signed APK identity/manifest verification; Android PackageManager
install/update acceptance; actual game's save retention/clipboard import;
physical Android touch/performance. A pass in one class is not a pass in the
others. If a real A→B pair cannot be executed, say **not run**, not "confirmed".
The previously passing Linux Godot GUI suite covers application save semantics,
not Android sandboxes or the installer.

Official references: [Android update rules](https://developer.android.com/google/play/app-updates),
[version codes](https://developer.android.com/studio/publish/versioning),
[apksigner](https://developer.android.com/tools/apksigner),
[ADB installation commands](https://developer.android.com/tools/adb),
[ARM translation](https://developer.android.com/studio/releases/emulator#30-0-0),
[16 KiB pages](https://developer.android.com/guide/practices/page-sizes).
