# CI status

Public repository: https://github.com/EthannYakabuski/snowpost-slide

The existing authentication accepted both sanitized source and `.github/workflows/ci.yml`. The hosted workflow is active: https://github.com/EthannYakabuski/snowpost-slide/actions/workflows/ci.yml

It runs gameplay/persistence/startup tests, isolated platform callback fixtures, achievement ZIP checks, source audit and Web export, followed by development APK/AAB exports and native alignment checks. It uses standard GitHub-hosted Ubuntu runners, no self-hosted runner or paid service, and three-day artifact retention. The immutable final commit, run URL and observed conclusion are recorded in the delivery's `verification/handoff.json` and task handoff.

Initial hosted checks passed all nine UI assertions but caught resources retained during immediate fixture shutdown. Verbose run 47558412658 identified `click.ogg` and its Ogg playback sequence: the audio mixing thread had not yet processed the stop. The fixture now allows 250 ms for that bounded teardown after freeing the game, while preserving strict leak/error detection. Temporary input events are explicitly released too. This changes test cleanup, not the exported gameplay or test assertions. Local reruns passed; the exact hosted outcome is recorded in the delivery handoff.

The manual Pages workflow is preserved under `ci/workflow-templates/pages.yml`. Repository Pages settings were not enabled or changed, and no live Pages URL is claimed. Local review and playable Web output are under `build/site`.
