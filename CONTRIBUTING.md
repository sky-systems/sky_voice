# Contributing to Sky Voice

## Report a problem

For a bug, include the Sky Voice version or commit, the FiveM edition and server artifact, and the steps to reproduce it. Mention the radio, phone or compatibility integration if it matters. Send suspected vulnerabilities through the [security policy](SECURITY.md).

## Submit a change

1. Start from `dev` and open a focused pull request against `dev`.
2. Use `TAG - imperative summary` for commits, for example `FIX - Keep the current radio channel visible`.
3. Describe what changed and which workflow you verified. For voice changes, name the edition you tested and note any differences in the other backend.

Keep the resource standalone. Check existing export names, arguments, return values and event payloads when changing an integration. The [installation guide](README.md#installation) covers local setup, and the [compatibility reference](COMPATIBILITY.md) lists the pma-voice exports and SaltyChat events.

## Release

Set the version in `sky_voice/fxmanifest.lua`, then tag the release commit with that same version, such as `0.1.0`. Pushing the tag runs the release workflow and publishes the FiveM resource ZIP, its SHA-256 checksum and the Windows TeamSpeak installer under GitHub Releases.

The installable ZIP contains the resource, its ready-to-use UI and its license. The source archives contain the FiveM resource in `sky_voice/` and the [TeamSpeak plugin source and build instructions](teamspeak_plugin/README.md#build-the-windows-plugin) in `teamspeak_plugin/`.
