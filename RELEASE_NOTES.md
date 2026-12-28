# Sky Voice 1.0.2

## What changed

- **FiveM Legacy** — Route voice directly to your game server's Mumble endpoint behind a game proxy or use a dedicated voice host. Sky Voice now reads the pma-voice settings `voice_externalAddress` and `voice_externalPort` and restores voice routes after a reconnect.
- **FiveM Enhanced** — Use the experimental Cfx voice gateway for external hosting. Sky Voice warns in the server console if Legacy endpoint settings are present.
- **Radio and phone calls** — Channel and transmission updates now use public FiveM events. Existing integrations keep the same event names and payloads.

## Updating from 1.0.1

1. Back up `sky_voice`, including your configuration and translations. Stop dependent resources, then stop `sky_voice`.
2. Replace the folder with `sky_voice` from `sky_voice-1.0.2.zip` and restore your custom settings. No new config keys, database steps or dependencies are required.
3. Check `server.cfg` and included files for old pma-voice settings. Remove unused addresses and ports. On a running server, [reset the active values](https://github.com/sky-systems/sky_voice/blob/1.0.2/README.md#external-voice-servers) too. **Leave `voice_externalDisallowJoin` off on your game server.** Use `set voice_externalDisallowJoin 0` if it was previously enabled.
4. Run `refresh`, then `ensure sky_voice` and start dependent resources. Keep pma-voice disabled.

External hosting is optional. Follow the [setup for your edition](https://github.com/sky-systems/sky_voice/blob/1.0.2/README.md#external-voice-servers) to configure or disable it. The Legacy endpoint is visible to players.

---

# Sky Voice 1.0.1

## What changed

- **Connecting to voice** — Early phone or radio assignments no longer interrupt setup. Sky Voice restores your saved speaking range and retries temporary channel allocation failures.
- **Radio** — A quick second push-to-talk press now starts transmission if you keep the key held. Releasing it, switching channels or being muted cancels the queued press. External radios can activate the microphone through the existing pma-voice event.
- **FiveM Enhanced** — A rejected channel change keeps the previous radio or call active. Switching instances retries proximity in the new instance. The HUD reflects temporary loss of proximity.
- **FiveM Legacy** — Server-assigned speaking distances work beyond the largest preset with megaphones disabled. Nearby player checks reuse their working data, and distant microphone stations are checked less often.
- **Phone integrations** — If a client-managed call is blocked, F8 shows the resource name and `call_authorization_required`. The phone setup section below explains the setting.
- **Updates** — The server checks GitHub once when the resource starts. The console shows a download link only when a newer stable release is available. You choose when to update.

## Updating from 1.0.0

1. Back up your existing `sky_voice` folder, including `config/`.
2. Stop dependent radio and phone scripts, then stop `sky_voice`. Replace the resource with the complete `sky_voice` folder from `sky_voice-1.0.1.zip`.
3. Restore your customized configuration and translations. There are no new config keys, database steps or required dependencies.
4. Run `refresh`, then `ensure sky_voice`. Start your phone and radio resources afterwards. Leave the original pma-voice resource disabled.

Keep the resource name `sky_voice` so saved range settings continue to load.

## Phone setup

For phones that assign calls on the server, keep `Config.allow_client_calls = false`. If your phone relies entirely on the client-side `addPlayerToCall` export, setting `Config.allow_client_calls = true` in `sky_voice/config/config.lua` lets any client request a shared call ID. Use this only if you accept client-managed access. Restart Sky Voice and the phone after changing this setting.
