# Verification record

Status: Android and Web gameplay verified. Final handoff records exact repository and package identities separately.

The single December 5 task was admitted as `gpt-6-astra` with `high` reasoning, confirmed by the coordinating task from the original admission response. No coding helpers or effort escalation. No second game run or schedule edits.

Initial storage: 48,339,402,752 bytes free on C:, shared by project, TEMP, Gradle and resolved AVD directories. Planning budget: 20 GiB incremental peak. Existing files/caches were not deleted or moved. Read-only installed API 30 emulator session; unrelated editor and shared ADB preserved.

Local checks completed: 326 model/persistence assertions including baseline three-star solutions for all 36 routes; nine touch-input/lifecycle callback fixtures; 74 platform fixtures covering Play Games progress submission, pending/cold-restart behavior, stale callbacks, earned/unearned rewards and durable third-round interstitial cadence. These are isolated fixtures, not live SDK evidence or physical-device play. The achievement validator passed 33 positive/negative checks and deterministic rebuilding. An initial UI test shutdown reported leaked resources; the subsequent verbose run exited cleanly with all nine assertions passing.

Achievement import follows the current official schema checked December 5: headerless metadata CSV, plural `AchievementsIconsMappings.csv`, flat archive and mapped 512-pixel icons. Default English needs no localization CSV. Console import/acceptance is not tested and no import is performed.

Official reference: https://developer.android.com/games/pgs/integrate-achievements#zip-file-guidelines

## Actual Android runtime

Installed final debug APK SHA256 `b8f4143662b0abca955704b56e82141facad44ccb3e82415b94b17239d0c37b0` (268,695,158 bytes) in one isolated read-only API 30 x86 emulator session. Ordinary `adb input swipe` gestures completed route 1 with three bullseyes, 450 points and three stars; the wallet increased from 60 to 109 stamps and XP to 56. Force-stop/relaunch retained progression. The gift paid 25 stamps once; a 100-stamp dock upgrade and the resulting 34-stamp balance survived another restart. A route with one parcel used survived restart and required explicit Resume.

Main menu, six route-map pages, workshop, five journal pages including records, daily gift/quest area, settings, campaign, pause/resume, result/retry and endless failure were exercised through ordinary app controls. All 36 routes have model-level solution coverage; native manual play did not complete all 36.

Google's menu test banner appeared. An actual rewarded test ad emitted an earned event; only after dismissal did the app resume paused with exactly two extra parcels and the once-only continuation flag. The third completed round displayed a real test interstitial; dismissal returned Home. Force-stop during subsequent reward attempts, including an immediate interruption, preserved failure with zero parcels and no continuation. The sample creative ignored an early Back press, so a user-dismissed-before-earned callback was not directly observed; unearned/stale/failure callbacks are covered by fixtures. No ad-install button was clicked. Privacy controls were invoked, but no regional consent form was required in this environment.

PGS sign-in/achievement/leaderboard buttons were exercised in disabled placeholder mode. Live Google Play Games authentication/submission is unverified. Fixture success is not backend proof.

## Actual Web runtime

Served the exported `build/site/play/index.html` over localhost HTTP and used the in-app browser's ordinary pointer click/drag API. A fresh profile showed 60 stamps. Three independent drags delivered three bullseyes, 450 points, three stars, +49 stamps and +56 XP. Reload showed 109 stamps, route 2 unlocked and Continue saved route. No JavaScript gameplay commands, injected saves or simulated reward callbacks were used for this proof. Browser gesture evidence is in the task's computer-use transcript; Android framebuffer evidence is preserved locally and curated below.

Static Web validation verified all 746 packed-entry checksums, required runtime JSON and main-scene identity, and found no unwanted entries. The export uses no Web threads. Web PCK SHA256 `da0537279ee1f5fd37c288152aacb06d32509ae27f22f9368c751e0eb01f7887`; WASM SHA256 `6498359ba889796a0d95a2f71113ac184badc0f2d84cf28f4103c7e399d2d547`.

## Build and capture limits

Development AAB: 96,035,553 bytes, SHA256 `f89aa4e000c6ef56b9690e0ff588cd06fc9610380b60df397e05bf81b5f55c28`. Both Android exports passed static 64-bit ELF LOAD-segment alignment checks. This does not establish Play eligibility, bundle delivery, ZIP/page alignment or execution on a 16 KB device. The APK was installed and played; the AAB was not installed through Play.

Capture profiles: phone 1080x1920 at 440 dpi; logical 7-inch 1200x1920 at 320 dpi; logical 10-inch 1600x2560 at 300 dpi. Six unmodified framebuffer images per profile are curated in `marketing/screenshots`, each with dimensions, timestamp, PNG SHA256 and installed APK SHA256. These are logical size/density checks, not physical devices or folding validation. Console resize-display access was unavailable, so isolated logical profiles were used. Initial System UI startup ANR was dismissed; that obstructed image is excluded from the gallery.

Physical devices, fold behavior, subjective audio/balance, thermal/performance and accessibility acceptance, production backends/IDs/signing, Play-delivered AAB and regional consent variants remain unverified. Seven original music loops are packaged; no subjective listening acceptance is claimed. A Gradle daemon shutdown diagnostic appeared on an earlier export, while the final builds and artifact checks passed.

Packaging precheck: 42,083,074,048 bytes free on the shared C: volume (39.19 GiB). No prior user files or caches were removed, moved or modified.

Generated splash illustration is marketing art. Screenshot evidence uses actual framebuffer captures and identifies installed APK SHA256 and exact dimensions. Logical phone/tablet profiles are not physical-device validation.

Final follow-through: the nine-delivery daily quest paid 65 stamps once and rejected a duplicate claim; all six map pages were traversed. APK v2 signature verification, APK 16 KB ZIP alignment (`zipalign -c -P 16 4`), and full APK/AAB ZIP CRC checks passed. The UI fixture now explicitly releases its two temporary InputEvent resources before shutdown; its final local run passed nine checks and exited without leaked-resource diagnostics. The review embed loads only on user request so it does not steal initial page focus. Both tablet Home captures were repeated after startup settled; all 18 curated PNG hashes match their receipts and the installed final APK digest.
