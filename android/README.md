# Jigsaw Joy: Android shell

A native Android app that hosts the HTML5 game from `../web/` in a locked-down WebView.
The game is bundled inside the APK and works fully offline. Photos used for custom puzzles never leave the device, and the app has no INTERNET permission.

| | |
|---|---|
| applicationId | `com.jigsawjoy.puzzle` (placeholder) |
| version | `versionCode 1`, `versionName 0.1.0-proto` |
| minSdk / targetSdk / compileSdk | 24 / 36 / 37 |
| Toolchain | AGP 9.5.3 (built-in Kotlin: KGP 2.2.10 bundled by AGP; kotlin-stdlib resolves to 2.2.20), Gradle 9.6.1 (wrapper), JDK 17+ (built with 21), build-tools 37.0.0 |
| Dependencies | `androidx.core:core-ktx` 1.20.0, `androidx.activity:activity-ktx` 1.13.1, `androidx.webkit:webkit` 1.18.0, `androidx.core:core-splashscreen` 1.2.0 |
| Permissions | `android.permission.VIBRATE` only |

## Build

```bash
# from the repo root
tools/build_android.sh              # clean + debug APK + release APK + release AAB + lintRelease + checks
SKIP_LINT=1 tools/build_android.sh  # same, without lint
```

The script writes these files to `dist/`:

- `JigsawJoy-debug.apk`
- `JigsawJoy-release.apk`
- `JigsawJoy-release.aab`
- `JigsawJoy-release-mapping.txt` (R8 mapping; upload it to Play Console for readable crash stack traces)

After the build, the script checks the output:

- `apksigner verify` on both APKs and `jarsigner -verify` on the AAB.
- `aapt2 dump badging`. The build fails on any permission other than VIBRATE.
- `assets/www/index.html` must be in both APKs and the AAB.
- The number of files in `web/` must match the number of files under `assets/www/`.

### Requirements

- An Android SDK with `platforms;android-37.0`, `build-tools;37.0.0` and `platform-tools`. The script finds it through `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `/opt/android-sdk`, `~/android-sdk` or `~/Android/Sdk`.
- JDK 17 or newer.

To set up the SDK from scratch (as done for this repo):

```bash
# cmdline-tools from https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip
# unzipped into $ANDROID_HOME/cmdline-tools/latest
yes | sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-37.0" "build-tools;37.0.0"
```

### How web/ gets into the APK

`web/` is the only source for the game. The Gradle task `:app:syncWebAssets` mirrors it, deleting stale files, into `app/build/generated/webAssets/.../www/`. That folder is registered as a generated asset source for every variant through `androidComponents.onVariants { sources.assets.addGeneratedSourceDirectory(...) }`. As a result:

- Android Studio builds and the script produce the same APK.
- Nothing generated is ever written under `src/`. As a safeguard, `app/src/main/assets/www/` is also gitignored.
- The build fails if `web/index.html` is missing.
- Files are excluded if they are dotfiles, `*.md`, `Thumbs.db` or under `node_modules/`.
- To build against a different folder, pass `-Pjigsaw.webDir=<path>`. A relative path is resolved from `android/app/`.

You can also run Gradle directly: `cd android && ./gradlew assembleDebug`.

## Signing

The release signing config reads `android/keystore.properties`, which is gitignored:

```properties
storeFile=/absolute/path/to/jigsawjoy-release.jks
storePassword=...
keyAlias=jigsawjoy
keyPassword=...
```

Instead of the file, you can set the environment variables `JIGSAWJOY_KEYSTORE_FILE`, `JIGSAWJOY_KEYSTORE_PASSWORD`, `JIGSAWJOY_KEY_ALIAS` and `JIGSAWJOY_KEY_PASSWORD`, for example in CI.

If neither the file nor the variables are set, the release build is signed with the debug key. The APK still installs, but Play will not accept it. Gradle logs a warning and `build_android.sh` prints `WARNING: release APK is DEBUG-signed`.

The prototype keystore was generated outside the repo:

- Keystore: `/tmp/claude-0/s/441123915040/scratchpad/keys/jigsawjoy-release.jks` (PKCS12, RSA 4096, alias `jigsawjoy`, valid 30 years).
- Passwords: `keystore.properties` in the same folder. `android/keystore.properties` is a copy of it.
- Signing scheme: APK Signature Scheme v2 and v3. v1 (JAR) signing is not used because minSdk 24 does not need it.

The scratchpad is temporary storage and can be wiped. Before anything goes to Play:

1. Move the `.jks` file and its passwords into a password manager or secrets store, and point `keystore.properties` or the env vars at the new location.
2. Enrol in **Play App Signing**, so this key is only the *upload* key and Google holds the app signing key. A lost upload key can then be reset through Play support. A lost app signing key cannot be replaced.

To use a different key, create one with `keytool -genkeypair -keystore my.jks -storetype PKCS12 -alias jigsawjoy -keyalg RSA -keysize 4096 -validity 10950` and point `keystore.properties` at it.

Debug and release builds have the same applicationId but different signing keys. To switch from one to the other on a device, uninstall the app first. This also clears local progress.

## JS bridge contract

The bridge is `androidx.webkit` `WebViewCompat.addWebMessageListener`. The app does not use `addJavascriptInterface`.

- The page sees a `window.NativeBridge` object, injected before page scripts run.
- It is injected only for the origin `https://appassets.androidplatform.net` and is only honoured from the main frame.
- It is available only if the device's WebView supports `WEB_MESSAGE_LISTENER`, which is true for any WebView from roughly the last five years. The page should still check `window.NativeBridge` before calling it.

### JS → native: `NativeBridge.postMessage(JSON.stringify(msg))`

| `msg` | Effect |
|---|---|
| `{type:"haptic", style:"tick"\|"light"\|"medium"\|"heavy"\|"success"\|"error"}` | Vibration (see table below). Skipped if the device has no vibrator. `tick` is throttled to at most one every 30 ms. |
| `{type:"ready"}` | Dismisses the splash screen. If it never arrives, the splash dismisses itself after 2500 ms. |
| `{type:"openUrl", url:"https://..."}` | Opens the link in the external browser. Only absolute `https` URLs are accepted. URLs with user-info, our own host, or more than 2048 characters are refused. Repeat calls within 1 s are ignored. |
| `{type:"exit"}` | `finish()` |

Every message is treated as untrusted:

- Messages over 4096 characters are dropped.
- The message must be valid JSON.
- Only the `type` values above are accepted, and their fields are validated.
- Anything else is silently dropped. Debug builds log dropped messages to logcat with the tag `JigsawJoy`.

How each haptic style is played:

| style | API 29+ | API 26–28 | API 24–25 |
|---|---|---|---|
| tick | `EFFECT_TICK` | one-shot 10 ms, amplitude 80 | 10 ms |
| light | `EFFECT_TICK` | one-shot 15 ms, amplitude 120 | 15 ms |
| medium | `EFFECT_CLICK` | one-shot 25 ms, amplitude 180 | 25 ms |
| heavy | `EFFECT_HEAVY_CLICK` | one-shot 40 ms, amplitude 255 | 40 ms |
| success | waveform `[0,18,60,28]`, amplitudes `[0,160,0,255]` | same | pattern |
| error | waveform `[0,40,50,40]`, amplitudes `[0,200,0,200]` | same | pattern |

On API 33+ vibrations use `USAGE_TOUCH`, so they follow the user's "touch feedback" intensity setting.

### Native → JS: hooks the page may define on `window`

| Hook | When | Contract |
|---|---|---|
| `__onAndroidBack()` | System back (button or gesture, including predictive back). | Must **synchronously** return `true` if the page handled back, for example by closing a modal or leaving a stage. Any other result, a missing hook, or a Promise makes the app `finish()`. |
| `__onAndroidPause()` | `Activity.onPause`, called just before `WebView.onPause()`. | Pause timers and music, and save progress **synchronously** to localStorage. |
| `__onAndroidResume()` | `Activity.onResume`, called just after `WebView.onResume()`. | Resume. |

### Photo input

- **Gallery:** `<input type="file" accept="image/*">` opens the Android photo picker (`PickVisualMedia`, images only). No storage permission is needed. On API 19–29 Google Play services provides a backported picker (declared through the `ModuleDependencies` metadata service). Where that is not available, the system document picker is used instead.
- **Camera:** `<input type="file" accept="image/*" capture="environment">` opens the system camera app (`TakePicture`). The photo is written to `cacheDir/camera/` through a non-exported FileProvider limited to that folder. The CAMERA permission is deliberately **not** declared, because `ACTION_IMAGE_CAPTURE` needs none unless it is declared. If no camera app exists, the gallery picker opens instead. Leftover captures are deleted on every app start.

How results reach the page:

- The page always gets exactly one result: the picked or captured image as a `File`, or an empty selection if the user cancels. If a new request comes in while one is still pending, the pending one is cancelled first. Without this, a dropped callback would leave the `<input>` dead.
- Camera photos arrive at full sensor resolution (12–50 MP JPEG). The web side should downscale them, for example with `createImageBitmap` plus a canvas, before cutting pieces. EXIF orientation is applied by Chromium's decoder.

### Origin and storage

- The page URL is `https://appassets.androidplatform.net/assets/www/index.html`, served by `WebViewAssetLoader`.
- The page has a real `https` secure-context origin, so `localStorage`, `IndexedDB`, WebAudio and `crypto.subtle` all work.
- Only `assets/www/` is reachable. Other APK assets and `..` paths are refused.

## Security decisions

- **No `INTERNET` permission.** The game is served from the APK, so the app is offline by construction and user photos cannot be uploaded. Even if INTERNET were added later, `shouldInterceptRequest` answers every non-app `http(s)` request with a 403, and missing app files with a 404.
- **Navigation allow-list** (`shouldOverrideUrlLoading`):
  - Our origin loads in the app.
  - Any other `https` main-frame navigation, such as a credits link, opens in the external browser with a 1 s debounce.
  - Everything else is blocked: `http:`, `intent:`, `file:`, `javascript:`, `content:` and others.
  - Popups are off: `setSupportMultipleWindows(false)`, and JS cannot open windows.
- **WebView settings:**
  - On: JavaScript, DOM storage.
  - Off: `allowFileAccess`, `allowContentAccess`, file-URL universal access, mixed content (`NEVER_ALLOW`), geolocation, zoom, algorithmic darkening (plus `forceDarkAllowed=false`).
  - `textZoom` is fixed at 100 because the game uses a fixed layout.
  - `mediaPlaybackRequiresUserGesture` is false so WebAudio sound effects play.
- **Page permission requests** (camera, mic, MIDI, geolocation) are always denied.
- **Remote debugging** (`setWebContentsDebuggingEnabled`) is on only in debug builds (`BuildConfig.DEBUG`).
- **Network security config:**
  - The manifest sets `usesCleartextTraffic="false"`.
  - The config disallows cleartext everywhere and trusts system CAs only. This is defence in depth, since the app makes no network requests.
- **Exported components:**
  - Exported: `MainActivity` (it is the launcher) and androidx `ProfileInstallReceiver` (protected by the `DUMP` permission).
  - Not exported: `FileProvider`, `InitializationProvider` and the photo-picker metadata service.
- **Permissions:** the manifest removes androidx.core's internal `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. It only backs `ContextCompat.registerReceiver`, which this app never calls. VIBRATE is the only permission left.
- **Crash resilience:**
  - `onRenderProcessGone` destroys the dead WebView and recreates the activity. After 3 renderer losses within 60 s it gives up with `finish()` rather than looping.
  - On API 29+ a hung renderer is terminated through `WebViewRenderProcessClient`, which leads into the same recovery path.
  - A missing or updating WebView provider shows a toast instead of crashing.
- **Release build:** R8 full-mode minify plus resource shrinking.
  - No `-keep` rules are needed because nothing is reflective. The bridge is a lambda, and androidx.webkit ships its own consumer rules.
  - Line numbers are kept so crash reports stay readable.
  - The encrypted dependency-info block is in the AAB (for Play) but not the APK.
- **Backup** (`allowBackup="true"` with explicit rules). Progress is backed up, photos are not sent to the cloud:
  - Cloud backup (`data_extraction_rules.xml` on API 31+, `backup_rules.xml` on API 23–30):
    - Includes only WebView **localStorage** (`app_webview/[Default/]Local Storage/`), which holds game progress.
    - Runs only when the backup is end-to-end encrypted (`disableIfNoEncryptionCapabilities` / `clientSideEncryption`).
    - **IndexedDB, where custom-puzzle photos live, is never sent to the cloud.**
  - Device-to-device transfer (local and started by the user): localStorage plus IndexedDB, so custom puzzles move to a new phone too.
  - Caches, including `cacheDir/camera`, are never backed up.
  - **Web team:** keep progress in localStorage and photos in IndexedDB so this split works.

## UI shell behaviour

- **Splash:** `core-splashscreen` shows a sky-blue screen with the icon's puzzle piece. It stays until `{type:"ready"}` arrives or 2500 ms pass, whichever is first. The window, root view and WebView background are all `#4FB6F0`, so there is no white flash at any point.
- **Immersive edge-to-edge:**
  - Status and navigation bars are hidden with `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE`, and hidden again whenever the window regains focus or the configuration changes.
  - The root view is padded only for display-cutout insets, plus the IME if one is ever shown. The game never draws under a notch.
- **Portrait and config changes:**
  - The activity is portrait only.
  - `configChanges` covers orientation, screen size, keyboard, uiMode, font scale, density, locale and more, so the WebView, and the game state in it, survives those changes without being recreated.
- **Touch:** long-press, text-selection menus and the system's own haptic feedback are disabled on the WebView. Overscroll glow and scrollbars are off.

## Target SDK

Google Play has required `targetSdk >= 36` for new apps and updates since 2026-08-31. This app sets targetSdk to **36** on purpose. The latest stable API is 37 (`platforms;android-37.x`), and the app compiles against it.

- On screens 600 dp and wider, API 36 still lets an app opt out of the rule that ignores orientation locks: `android.window.PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY`. With the opt-out, the portrait lock is honoured on tablets and foldables.
- API 37 removes that opt-out. Before Play's next annual target bump, expected around August 2027, the web layout must also work at landscape and tablet aspect ratios. Then raise targetSdk to 37 and delete the `<property>`.

Lint reports two warnings, both of which reflect these decisions:

- `OldTargetApi`, for the deliberate targetSdk 36.
- `AndroidGradlePluginVersion`, because Gradle 9.6.1 is pinned. It is AGP 9.5's tested default. Newer Gradle 9.8+ produces deprecation warnings from the Kotlin Gradle plugin bundled with AGP.

The two orientation checks (`LockedOrientationActivity`, `DiscouragedApi`) are suppressed on `MainActivity` because portrait-only is a product requirement.

## Launcher icon

- Adaptive icon (`mipmap-anydpi-v26`) with three vector layers:
  - Background: sky gradient `#4FB6F0 → #2E8BE0`.
  - Foreground: a chunky orange→pink puzzle piece with a navy outline, gloss highlight and a small face.
  - Monochrome: for Android 13+ themed icons.
- Legacy PNGs in `mipmap-*dpi` for API 24–25.
- The source is `tools/android_icon/gen_icon.py`, which writes the vector drawables and preview SVGs. `tools/android_icon/render_png.js` uses Playwright Chromium to rasterize the legacy PNGs.
