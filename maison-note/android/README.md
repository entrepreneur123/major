# MAISON NOTE: Android shell

A native Android app that hosts the web app in `../web/` in a locked-down WebView.
Everything is bundled inside the APK and works offline. The app has no INTERNET permission.
Wish lists, reviews, the nickname and recent searches stay on the device (WebView localStorage).

The shell was adapted from this repository's `android/` (Jigsaw Joy) shell. The security model is the same; what changed is listed under "Differences from the template".

| | |
|---|---|
| applicationId | `com.maisonnote.app` (placeholder: confirm the name and trademark before Play) |
| version | `versionCode` and `versionName` in `app/build.gradle.kts` |
| minSdk / targetSdk / compileSdk | 24 / 36 / 37 |
| Toolchain | AGP 9.5.3 (built-in Kotlin), Gradle 9.6.1 (wrapper), JDK 17+, build-tools 37.0.0 |
| Dependencies | `androidx.core:core-ktx` 1.20.0, `androidx.activity:activity-ktx` 1.13.1, `androidx.webkit:webkit` 1.18.0, `androidx.core:core-splashscreen` 1.2.0 |
| Permissions | `android.permission.VIBRATE` only |

## Build

```bash
# from maison-note/
tools/build_android.sh              # clean + debug APK + release APK + release AAB + lintRelease + checks
SKIP_LINT=1 tools/build_android.sh  # same, without lint
```

Outputs in `maison-note/dist/` (gitignored): `MaisonNote-debug.apk`, `MaisonNote-release.apk`, `MaisonNote-release.aab`, `MaisonNote-release-mapping.txt`.

The script then verifies the signatures (`apksigner`, `jarsigner`), that VIBRATE is the only permission, that `assets/www/index.html` is in both APKs and the AAB, and that `web/` and `assets/www/` hold the same number of files.

`web/` is copied into the APK by the Gradle task `:app:syncWebAssets` (into `app/build/generated/...`, never into `src/`). Override the source with `-Pmaison.webDir=<path>`.

### Launcher icon

The adaptive icon is vector (`res/drawable/ic_launcher_*.xml`). API 24–25 have no adaptive icons, so PNGs are rendered from the same artwork:

```bash
node tools/make_icons.cjs <foreground-108.svg> '#FFFFFF'
```

## Signing

Release signing reads `android/keystore.properties` (gitignored) or the env vars `MAISONNOTE_KEYSTORE_FILE`, `MAISONNOTE_KEYSTORE_PASSWORD`, `MAISONNOTE_KEY_ALIAS`, `MAISONNOTE_KEY_PASSWORD`. Without them the release build is **debug-signed**: it installs, but Play will not accept it, and the build script prints a warning. No keystore was created for this prototype.

## JS bridge contract

Same as the template: `androidx.webkit` `WebViewCompat.addWebMessageListener`, injected as `window.NativeBridge` for `https://appassets.androidplatform.net` only, main frame only. No `addJavascriptInterface`.

JS → native (`NativeBridge.postMessage(JSON.stringify(msg))`), every message size-capped, parsed and validated:

| `msg` | Effect |
|---|---|
| `{type:"haptic", style:"tick"\|"light"\|"medium"\|"heavy"\|"success"\|"error"}` | Vibration; `tick` throttled to one per 30 ms |
| `{type:"ready"}` | Dismisses the splash (else it dismisses itself after 2500 ms) |
| `{type:"openUrl", url:"https://..."}` | Opens another host in the external browser (https only, 1 s debounce) |
| `{type:"share", text:"..."}` | Opens the system share sheet with the text (1-1,000 characters) |

Native → JS hooks the page defines (see `web/js/app.js`):

| Hook | Contract |
|---|---|
| `__onAndroidBack()` | Returns `true` synchronously if handled (closes a sheet, goes back in the in-app history, goes home, or shows "press back again to exit"). Anything else finishes the activity. |
| `__onAndroidPause()` | Called before `WebView.onPause()`; the app saves on every change, so it does nothing. |
| `__onAndroidResume()` | Re-renders the home and index screens if a new week started while the app was in the background. |

## Differences from the template

- **System bars visible** (not immersive): edge-to-edge with white bars and dark icons; the WebView is padded for the status bar, navigation bar, display cutout and keyboard (`WindowInsets`), so inputs stay above the keyboard.
- **Text size follows the system font size**: `textZoom = fontScale × 100`, clamped to 85–130, updated on configuration changes.
- **Long-press allowed** so text in the review and search fields can be selected and pasted. The page's CSS disables selection on buttons, cards and bars.
- **Removed**: photo picker, camera, FileProvider, the photo-picker metadata service, `appCategory="game"` / `isGame`.
- **Media**: `mediaPlaybackRequiresUserGesture = true` (the app plays no media).
- **Colours**: window, root and WebView backgrounds are white (`#FFFFFF`), matching the page, so there is no colour flash. Splash: white with the monogram.
- **Return after a kill**: the current screen (`#/...`) is saved in `onSaveInstanceState` and opened again, so coming back from the browser does not start at home.
- **Old WebView**: below version 88 the page would stay blank (CSS `aspect-ratio`, `||=`), so the app asks for a WebView update instead.
- **Backup**: only WebView localStorage (cloud backup only when end-to-end encrypted; also device-to-device transfer).
- **Strings**: Korean (`localeFilters = ko`).

## Not verified

- No physical device or emulator run (this container has no KVM). What did pass (2026-12-21): `tools/build_android.sh` end to end (debug APK, release APK, release AAB), `lintRelease` with 0 errors and 2 warnings (`OldTargetApi`, deliberate, see above; a newer Gradle exists), signature checks, VIBRATE as the only permission, and all 30 `web/` files present in `assets/www/`. The page itself was tested in desktop Chromium at a 390×844 mobile viewport.
- The release APK is signed with the debug key until a release keystore is configured.
