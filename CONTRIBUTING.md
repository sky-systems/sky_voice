# Contributing to Sky Voice

## Report a problem

For a bug, include the Sky Voice version or commit, the FiveM edition and server artifact, and the steps to reproduce it. Mention the radio, phone or compatibility integration if it matters. Send suspected vulnerabilities through the [security policy](SECURITY.md).

## Submit a change

1. Start from `dev` and open a focused pull request against `dev`.
2. Use `TAG - imperative summary` for commits, for example `FIX - Keep the current radio channel visible`.
3. Describe what changed and which workflow you verified. For voice changes, name the edition you tested and note any differences in the other backend.

Keep the resource standalone. Check existing export names, arguments, return values and event payloads when changing an integration. The [installation guide](README.md#installation) covers local setup. The [API index](README.md#sky-voice-api) links to Enhanced, Legacy, TeamSpeak and shared APIs. See [Compatibility](COMPATIBILITY.md) for PMA, SaltyChat and YaCA Voice.

<a id="release"></a>

## Build and release

CI checks Lua 5.4 and 5.5 and the JavaScript shipped with Voice System. The Windows build also packages the FiveM resource with a SHA-256 checksum and compiles the TeamSpeak addon. Download the packages from the corresponding CI run to review the build.

Set the version in `sky_voice/fxmanifest.lua`, then tag the release commit with the same numeric version, for example `1.1.0`. The tag workflow verifies the version, runs the same package build and publishes the verified files under GitHub Releases.

The installable ZIP contains the resource, its ready-to-use UI and its license. The source archives contain the FiveM resource in `sky_voice/` and the [TeamSpeak plugin source and build instructions](teamspeak_plugin/README.md#build-the-windows-plugin) in `teamspeak_plugin/`.
