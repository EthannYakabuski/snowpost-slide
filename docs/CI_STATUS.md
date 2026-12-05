# CI status

Public repository: https://github.com/EthannYakabuski/snowpost-slide

The existing authentication accepted both sanitized source and `.github/workflows/ci.yml`. The hosted workflow is active: https://github.com/EthannYakabuski/snowpost-slide/actions/workflows/ci.yml

It runs gameplay/persistence/startup tests, isolated platform callback fixtures, achievement ZIP checks, source audit and Web export, followed by development APK/AAB exports and native alignment checks. It uses standard GitHub-hosted Ubuntu runners, no self-hosted runner or paid service, and three-day artifact retention. The immutable final commit, run URL and observed conclusion are recorded in the delivery's `verification/handoff.json` and task handoff.

Initial hosted checks passed all nine UI assertions but caught resources retained during immediate fixture shutdown. Verbose runs identified `click.ogg` and its Ogg playback sequence under the Linux headless dummy audio backend; a 250 ms teardown wait did not resolve it. The input/lifecycle fixture now disables profile sound and music, which are outside its scope, and explicitly releases temporary input events. Strict leak/error detection and every assertion remain enabled. This changes the test setup, not exported gameplay. Local reruns passed; the exact hosted outcome is recorded in the delivery handoff. Subjective audio quality and physical-device playback have not been verified.

The manual Pages workflow is preserved under `ci/workflow-templates/pages.yml`. Repository Pages settings were not enabled or changed, and no live Pages URL is claimed. Local review and playable Web output are under `build/site`.
