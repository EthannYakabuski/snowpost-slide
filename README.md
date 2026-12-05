# Snowpost Slide

Pull back, release, deliver. A portrait winter postal arcade built with Godot 4.5.1 Compatibility. Glide a parcel sled into the delivery rings; use rail bounces for a score bonus. Three deliveries finish a route. Three clean shots earn three stars.

36 routes, six districts, daily route, endless shift, daily gifts and quest, postal XP, three upgrades, 20 achievements and three leaderboards. Android is primary; single-threaded Web is included. Normal retries are free.

## Run and build

Open `project.godot` with Godot 4.5.1 and press Play. Drag the sled backward from its glowing launch circle, then release. The stopping-point guide assumes no collision. Pause keeps the active delivery; Home offers Resume on restart. Results settle rewards once per run.

With installed Python, Godot export templates, Android SDK and JDK 17:

```text
python tools/engine.py import --editor --import --quit
python tools/engine.py model-tests --script tests/test_game.gd -- --qa-profile=user://qa-snowpost-test.json
python tools/engine.py ui-tests --script tests/test_ui.gd -- --qa-profile=user://qa-snowpost-ui.json
python tools/build.py Web
python tools/build.py "Android Test APK"
python tools/build.py Android
python tools/build_achievement_import.py
python tools/build_achievement_import.py --self-test
python tools/make_review.py
```

Set `GODOT` to your Godot executable. Android builds create a disposable debug keystore under ignored `build/signing`; never use this key for production. APK is for direct testing. The development AAB is not a Play-ready release. No Windows build is provided. Serve `build/site` over localhost HTTP for Web and review; direct `file:` loading cannot run Godot Web.

## Services and publication

`platform/config.json` contains test-mode settings and blank Play Games app/achievement/leaderboard IDs. Google sample ad units are selected by the adapter. Supply production IDs and configure the Android application/signing in the backend before a release; test real account behavior separately. Menu banner, every-third-round transition interstitial and opt-in failure continuation are integrated. Earned callbacks are finalized after dismissal; unavailable or cancelled ads grant nothing. Web has local progress and honest unavailable fallbacks.

Local saves are stored in Godot's application user data directory, with a validated backup. Cloud save synchronization is not implemented. In-flight saves require explicit Resume. Achievements and leaderboard submissions are queued locally until production mappings/sign-in are available.

`marketing/play-games-achievements/snowpost-slide-achievements-google-play.zip` is intended for Console bulk import after review. It is locally validated, not Console-imported. Default English only; mapping worksheets identify where final backend IDs go.

See `docs/VERIFICATION.md` for exact build identities, runtime evidence and limitations; `docs/CI_STATUS.md` for actual hosted results. Review: `build/site/review/index.html`. All original code is Apache-2.0; supplied asset and plugin licenses are preserved in `LICENSES`.
