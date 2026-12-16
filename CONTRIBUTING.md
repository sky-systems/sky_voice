# Contributing to Sky Voice

## Report a problem

For a bug, include the Sky Voice version or commit, the FiveM edition and server artifact, and the steps to reproduce it. Mention the radio, phone or compatibility integration if it matters. Send suspected vulnerabilities through the [security policy](SECURITY.md).

## Submit a change

1. Start from `dev` and open a focused pull request against `dev`.
2. Use `TAG - imperative summary` for commits, for example `FIX - Keep the current radio channel visible`.
3. Describe what changed and which workflow you verified. For voice changes, name the edition you tested and note any differences in the other backend.

Keep the resource standalone. Check existing export names, arguments, return values and event payloads when changing an integration. The [installation guide](README.md#installation) covers local setup, and the [compatibility reference](COMPATIBILITY.md) lists the pma-voice exports and SaltyChat events.

## Release

1. Update the version in `sky_voice/fxmanifest.lua` and prepend the matching entry to [RELEASE_NOTES.md](RELEASE_NOTES.md). Start with `# Sky Voice <version>` and separate entries with `---` on its own line.
2. After CI passes, push the matching numeric tag on the release commit, for example `1.0.2`. No GitHub draft is needed.

GitHub Actions uses the tag as the release title and the first entry as the description. It publishes `sky_voice-<version>.zip`, its SHA-256 checksum and the Windows TeamSpeak installer `sky_voice.ts3_plugin` automatically.

The installable ZIP contains the resource, its ready-to-use UI and its license. The source archives contain the FiveM resource in `sky_voice/` and the [TeamSpeak plugin source and build instructions](teamspeak_plugin/README.md#build-the-windows-plugin) in `teamspeak_plugin/`.
