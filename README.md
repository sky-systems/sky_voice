<p align="center">
  <img src="assets/readme/sky-voice-banner.png" alt="Sky Voice System for FiveM Enhanced">
</p>

<h1 align="center">Sky Voice: Free Voice Chat for FiveM Enhanced</h1>

<p align="center">
  <strong>Native proximity voice, push-to-talk radio and phone calls for your FiveM server.</strong><br>
  Standalone with OneSync. Also compatible with FiveM Legacy.
</p>

<p align="center">
  <img alt="Price: free" src="https://img.shields.io/badge/price-free-22c55e?style=for-the-badge">
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-2563eb?style=for-the-badge"></a>
  <img alt="FiveM Enhanced and FiveM Legacy" src="https://img.shields.io/badge/FiveM-Enhanced%20%7C%20Legacy-c59b49?style=for-the-badge">
</p>

<p align="center">
  <a href="https://www.sky-systems.net/docs/scripts/voice-system/overview"><strong>Documentation</strong></a>
  &nbsp;&bull;&nbsp;
  <a href="#installation"><strong>Installation</strong></a>
  &nbsp;&bull;&nbsp;
  <a href="#sky-voice-api"><strong>API reference</strong></a>
  &nbsp;&bull;&nbsp;
  <a href="https://discord.gg/sky-systems"><strong>Discord support</strong></a>
</p>

---

**Jump to** [Player and admin settings](#in-game-settings) · [Megaphones and microphones](#megaphones-and-microphones) · [Supported voice modes](#supported-voice-modes) · [Integrations](#integrations)

Configure speaking ranges in-game, use two radio frequencies with separate push-to-talk bindings and set up fixed microphones for events.

![Server setup](assets/readme/server-setup.svg)

## Installation

1. Download `sky_voice-<version>.zip` from the **Assets** of a [GitHub release](https://github.com/sky-systems/sky_voice/releases) or use **Code → Download ZIP** in this repository. Extract the archive and copy its inner `sky_voice` folder into your FiveM resources. Both archives include the UI.
2. Enable OneSync and disable other voice managers, including built-in voice in resources such as vMenu. If you're replacing pma-voice, move its original folder outside the active resources directory and remove its startup entry.
3. Add the native block for your edition to `server.cfg`. To pilot the optional provider, follow the [TeamSpeak 3 setup](teamspeak_plugin/README.md).

### Enhanced

Use an artifact that includes the November 11, 2026 voice API update or later. [Cfx patch notes](https://github.com/citizenfx/rfc/discussions/627)

```cfg
set sv_voiceChat true
setr sv_mumble false
voice_internal
ensure sky_voice
```

### Legacy

```cfg
setr voice_useSendingRangeOnly true
ensure sky_voice
```

Once connected, enable voice chat and select your microphone in FiveM's settings.

When updating a running server, run `refresh` before restarting `sky_voice` so clients receive any new files listed in the resource manifest.

## In-game settings

- `/voice_settings` opens or closes Voice Settings. Config key `Settings`.
- `/voice_admin` opens Voice Management. Config key `Admin`. Requires `sky_voice.admin`.
- **F11** cycles the speaking range. Config key `Cycle`, command `voice_cycle`.
- **`/voice_range`** shows the current speaking radius for three seconds. Set `Config.Commands.RangePreview = false` to disable it.
- **Left Alt** is primary radio push-to-talk. Config key `Radio`, command `voice_radio`.
- Secondary radio push-to-talk is unbound by default. Config key `SecondaryRadio`, command
  `voice_radio_secondary`.
- `/voice_volume <percent>` sets radio and call playback volume on Legacy and TeamSpeak. Config key
  `Volume`.
- `/voice_intent speech` or `/voice_intent music` changes the Legacy microphone intent. Config key `Intent`.
- `/voice_mute <serverId> [seconds] [reason...]` toggles a server mute from the console or an authorized
  player. Config key `Mute`.
- `/voice_microphone place [profile]` or `/voice_microphone remove` manages a temporary microphone.
  Config key `Microphone`. Requires `sky_voice.admin`.

Set the names under `Config.Commands` without the chat slash. Radio bindings add `+` for press and `-` for release. Assign the secondary key under **Settings → Key Bindings → FiveM** using its **Voice** label. Players can join two frequencies and transmit on either with its own key. [Shared commands](sky_voice/config/config.lua)

`/voice_mute 42 300 Repeated microphone spam` mutes player 42 for five minutes. The mute notice shows the duration and reason. Omit the seconds to use the 15-minute default, or use `0` for an indefinite mute. Run `/voice_mute 42` again to unmute the player.

The voice HUD shows your speaking mode, effective distance and active radio or call connections on both editions. Its bars animate green when you speak and turn red when the game or server reports that voice is blocked. Under **Personal → HUD**, choose the visibility and position of the range HUD and mute notice. Changes are saved on your client. **Reset** restores the server defaults.

**Personal** lets players pick a speaking range. On Legacy, the menu also offers separate radio and call volume sliders. The radio slider covers both the primary and secondary channel. With `setr voice_useNativeAudio true`, players can set each radio output to Left, Center or Right. Both default to Center, which uses the regular radio mix and any configured radio effect. Left and Right use dedicated Sky Voice submixes.

In native Enhanced, set the overall voice playback level in FiveM. With TeamSpeak, use **Personal** in `/voice_settings` for separate primary radio, secondary radio and call levels and output positions. Personal audio preferences are saved on the client.

**Radio mic clicks** controls the short tones when you start or stop transmitting and when incoming radio traffic starts or stops. It works with both frequencies in Legacy, Enhanced and TeamSpeak. **Script controlled** follows the radio integration, **Always** enables the tones and **Off** silences them. Dispatch uses its own device sounds while its radio is available.

In native mode, the menu shows read-only FiveM voice and microphone settings when the client exposes them. TeamSpeak mode reads audio status from the plugin. Radio integrations assign channels through the [Sky Voice API](#sky-voice-api).

**Voice Management** appears for players with the `sky_voice.admin` ACE. Open it directly with `/voice_admin` or select the Administration tab in Voice Settings. Admins can add, rename and remove speaking ranges and select a default. The server keeps the saved profile across restarts. It rounds distances to 0.1 m and sorts presets by distance. Each distance must be unique. Players keep their selected preset when it is renamed or moves in the list. Removing it selects the default for affected players.

Use the player search in **Voice Management** to select a connected player. Admins with the mute command permission can mute with a reason and duration or clear a moderation mute. The GTA V map covers the mainland and Cayo Perico. Pan and zoom to check player positions, routing buckets, and the configured TeamSpeak radio towers. Select a player in the list to center the map. Positions update when you open the tab or click **Refresh**. Set `Config.Admin.Map = false` to disable the map and its position reads.

Set `Config.allow_ingame_range_edit = false` to manage the presets through `Config.modes` and `Config.default_mode`. The player list and moderation remain available. Restart `sky_voice` to apply the change. Setting the switch back to `true` restores any saved Voice Management profile.

By default, dead and downed players can hear others and cannot transmit. Set `Config.DeathVoice.Mode` to `"none"` for no incoming voice or `"full"` to keep voice active. A medical integration can set its own mode through [the death voice API](api/shared.md#death-voice-and-scoped-mutes). A revive clears the death restriction and leaves any moderation mute in effect.

### Voice Test

Set `Config.VoiceTest = true` on your test server and use `/voice_test` with the `sky_voice.admin` ACE. Select the connected participants and pick a test.

- **Radio.** Assign the same frequency to participants in either radio slot. Use each participant's PTT binding to check both directions. The playback mode controls appear on Enhanced and TeamSpeak.
- **Phone.** Connect the participants with the same test call ID. Try the in-call microphone mute, playback mode and, on TeamSpeak, speakerphone.
- **Proximity.** Set or reset the speaking range and move participants into test buckets. The bucket field defaults to 0 for returning to the main world.
- **Megaphone and mute.** Try a profile, custom range or configured microphone station. Check the mute notice with a duration and reason.
- **Audio filters.** On Legacy with Native Audio and in TeamSpeak mode, pick a sending player, voice route and filter. Use **Reset filter** to remove the test override. It expires when the player disconnects or Sky Voice restarts.

Close the panel to speak and use the game's PTT bindings. Reopen it to change or remove the test assignments.

### Permissions

- `sky_voice.admin` — Open Voice Management, view the enabled position map, edit enabled speaking presets and manage temporary microphones.
- `command.voice_mute` — Run the default mute command. The admin panel also checks this ACE before changing a player's moderation mute. After renaming `Config.Commands.Mute`, grant `command.<newName>`. The mute defaults to 900 seconds. Use `0` for a mute without a timer.

```cfg
add_ace group.admin sky_voice.admin allow
add_ace group.admin command.voice_mute allow
```

Frequencies accept joins by default. Register a server-side channel check for each frequency your integration wants to restrict. [Radio access checks](api/shared.md#radio)

### Configuration

Edit the defaults in [config/config.lua](sky_voice/config/config.lua). When in-game editing is enabled, a saved server profile takes precedence for the presets and default selection.

- `VoiceBitrate`
  - `64000`
  - Voice encoding bitrate in bits per second on Legacy and Enhanced.
- `RangeHud.Enabled`
  - `true`
  - Default visibility of the speaking range HUD.
- `RangeHud.Position`
  - `"bottom-right"`
  - Default position of the speaking range HUD.
- `MuteHud.Enabled`
  - `true`
  - Default visibility of the mute notice with the duration and reason.
- `MuteHud.Position`
  - `"top-center"`
  - Default position of the mute notice.
- `allow_ingame_range_edit`
  - `true`
  - Allow admins to edit speaking range presets and their default in Voice Management.
- `modes`
  - Whisper 1.5 m, Normal 5 m, Shouting 12 m
  - Presets with a stable `name`, `distance` in metres and an optional display `label`.
- `default_mode`
  - `2`
  - One-based index of the default preset.
- `max_modes`
  - `16`
  - Maximum number of presets in a server profile. Also caps the number of local pma preset edits.
- `max_proximity_distance`
  - `50.0`
  - Maximum distance in metres for configured presets and server overrides. The minimum is 0.5 m.
- `mode_key`, `radio_key` and `secondary_radio_key`
  - `F11`, `LMENU` and `""`
  - Default bindings for range cycling and both radio slots. An empty string leaves a key unbound.
- `legacy_interval_ms`
  - `200`
  - Refresh interval for Legacy proximity targets.
- `allow_client_calls`
  - `false`
  - Allow clients to join calls in a shared client-managed namespace. Use this for phone scripts that manage call authorization on the client.

Both HUD elements accept `top-left`, `top-center`, `top-right`, `center-left`, `center`, `center-right`, `bottom-left`, `bottom-center`, or `bottom-right`.

Start with **64 kbit/s** on both editions. If players hear dropouts or choppy voice, try `Config.VoiceBitrate = 48000` and restart `sky_voice`. Voice Settings displays the value FiveM received. Set `Config.VoiceBitrate = false` to manage `voice_inBitrate` through `server.cfg`. [FiveM voice bitrate](https://docs.fivem.net/docs/client-manual/console-commands/#voice_inbitrate)

Set client convars in `server.cfg` before `ensure sky_voice`.

- `setr sky_voice_locale de` — Set the language of Voice Settings, HUD notices, and command suggestions. The default is `en`. [Translations](sky_voice/config/locales)
- `setr voice_inBitrate 64000` — Set the server's voice bitrate when `Config.VoiceBitrate` is set to `false`.
- `voice_defaultCycle` and `voice_defaultRadio` — Override the default key bindings from the Lua config.
- `setr voice_enableUi 0` — Start with the speaking range HUD hidden. Players can change this in Voice Settings.
- `voice_enableProximityCycle` and `voice_enableRadioAnim` — Set either to `0` to disable range cycling or the radio animation, respectively. Both default to `1`.
- `voice_allowSetIntent` — Set to `0` to disable `voice_intent` on Legacy. Defaults to `1`.
- `setr voice_useNativeAudio true` — Enable native audio on Legacy when using Mumble submixes. [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#submixes)

Use the same locale codes as Sky Jobs Base. Voice System supports `ar`, `cn`, `cz`, `de`, `en`, `es`, `fi`, `fr`, `hu`, `it`, `nl`, `pl`, `pt`, `rs`, `ru`, `se`, and `sl`.

### Voice connection notice

[config/voice_connection.lua](sky_voice/config/voice_connection.lua) controls the notice that appears when FiveM voice is off, Legacy voice cannot connect or the TeamSpeak voice session is unavailable.

- `"floating"` is the default. It shows a notice at the bottom centre while gameplay continues. Set `Position` to move it.
- `"fullscreen"` covers the screen and disables gameplay controls until voice returns. Esc opens the game menu so players can change their voice settings. The notice yields while the pause menu or another focused NUI is open.
- `"off"` disables the notice and its checks.

The notice waits through short interruptions and closes automatically when voice is ready. Set the delays, tips, optional microphone and TeamSpeak checks, and support message in the same file. TeamSpeak support channels are exempt by default. Set `TeamSpeakAddress` to the public address players should connect to and `TeamSpeakChannel` to the name of the required TeamSpeak channel. The notice shows each detail when it helps with the current issue. You can override messages by issue, edit translations in [config/locales](sky_voice/config/locales), and change the layout in [ui/voice-connection.css](sky_voice/ui/voice-connection.css). Restart `sky_voice` to apply config and styling changes.

### Audio effects and interiors

Use [config/effects.lua](sky_voice/config/effects.lua) to set Legacy defaults and define reusable Legacy and TeamSpeak profiles. The included `disguise` profile is available to server integrations through [the audio effects API](api/shared.md#audio-effects). On Legacy, enable `setr voice_useNativeAudio true` in `server.cfg`.

With the shipped settings, native Enhanced separates proximity voice by routing bucket and GTA interior room. Native Legacy muffles nearby voice across room and interior boundaries when Native Audio is enabled. Both settings leave regular radio and calls alone. TeamSpeak has its own [room, floor and vehicle controls](teamspeak_plugin/README.md#proximity-acoustics).

### Radio animations

`Config.RadioAnimation` sets the default animation for both push-to-talk bindings. The included presets are `shoulder` and `earpiece`. Each optional clothing rule selects a preset using a ped model, clothing component and drawable, with an optional texture. The first matching rule wins. Use the clothing IDs from your server's outfits. Set `Enabled = false` to turn the animations off.

## Megaphones and microphones

Configure speaking distances under `Config.Megaphone.Profiles`. The shipped profiles are `megaphone` at 35 m and `microphone` at 80 m. The speaker uses their usual voice input. An explicit server proximity override takes precedence. Turning off amplification restores the effective range for the player's current settings.

### Handheld megaphone

1. Start `sky_base` with your inventory integration. Set `Config.Megaphone.Items.megaphone.Enabled = true`. The included item uses the 35 m `megaphone` profile with the `pa` effect on Legacy Native Audio and TeamSpeak. Enhanced uses the selected range.
2. With Ox Inventory, add `['megaphone'] = { label = 'Megaphone', weight = 600, stack = false, close = true, consume = 0 }` to `ox_inventory/data/items.lua`. Copy the packaged [megaphone.png](sky_voice/ui/items/megaphone.png) to `ox_inventory/web/images/` and restart the inventory before Sky Voice. Use your inventory's own image folder on other providers.
3. Give the item to players. Use it on foot to toggle the megaphone. A different configured item switches profiles. Entering a vehicle, losing the active item, getting muted or changing routing buckets ends amplification.

Add more keys under `Items` and reference the corresponding entries under `Profiles`. Old configs with the single `Item` table still work. For example, a second item can use a longer profile.

```lua
Config.Megaphone.Profiles.event_horn = { distance = 55.0, effect = "speaker" }
Config.Megaphone.Items.event_megaphone = {
    Label = "Event megaphone", Weight = 850, Profile = "event_horn", Image = "megaphone.png"
}
```

### Vehicle megaphone

The vehicle megaphone ships enabled for GTA's Emergency class (18), including add-on vehicles in that class. `Classes` accepts numeric IDs and the [aliases listed in the config](sky_voice/config/config.lua). Add specific spawn names through `Models` or deny them through `ExcludedModels`.

`Seats = { -1, 0 }` allows the driver and front passenger. Use `Jobs = { police = 0, sheriff = 1 }` to require a job and minimum grade through `sky_jobs_base`. On artifacts where the class native is client-side, the server uses the reported class and verifies the current vehicle, seat, configured jobs and model rules itself. Set `Classes = {}` and fill `Models` to require a server-verified model for every use.

The key is unbound by default. Set `Key` in that section or bind **Voice · Vehicle megaphone** in FiveM. Hold it to amplify your usual voice input. Amplification ends on release or when the player changes to an ineligible seat, job or vehicle, or changes routing buckets.

### Microphone stations and script access

Server scripts can also pass a numeric distance in metres, including fractional values. `Config.Megaphone.MaxCustomDistance` caps numeric requests at 150.0 m by default. Named profiles keep their configured distances.

Fixed microphones are defined under `Config.Megaphone.Stations`. Set the `position` as a table with `x`, `y` and `z`, plus an interaction `radius` and a `profile`. Set `bucket` to restrict a station to an instance, or omit it to allow one speaker per routing bucket. The example `festival_stage` uses the Vespucci Beach Festival booth position. The server releases a station when its speaker leaves the radius or changes routing buckets. Spatial audio follows the speaker inside that radius.

Set `Config.Megaphone.Target` to `"ox_target"` for third-eye interaction or `"none"` for the custom **E** prompt. The E prompt also takes over if Ox is unavailable. Set `interact = true` on each station players can toggle. The included festival station uses E by default. Choose `"code"` for server exports only. The server checks the station's access mode, interaction radius, routing bucket and occupancy.

With **E** or Ox Target enabled, admins can stand at an event location and use `/voice_microphone place`. This creates a temporary station at their position and routing bucket. The default profile is `microphone`. Pass another configured profile if needed. The interaction radius comes from `Config.Megaphone.TemporaryStationRadius` and defaults to 2 m. Use `/voice_microphone remove` next to the station to remove it early. Temporary stations expire when the resource or server restarts.

An inventory script can equip a portable profile from server code after checking item ownership and clear it on unequip. A stage script can activate a fixed station after granting access. Both exports are managed by the calling resource, which can release its own amplification. Stopping that resource also releases it.

```lua
-- Portable megaphone in an authorized item handler.
local ok, failure = exports.sky_voice:setPlayerMegaphone(playerId, "megaphone")

-- A custom distance supplied by the calling script.
local ok, failure = exports.sky_voice:setPlayerMegaphone(playerId, 120.5)

-- Fixed microphone in an authorized stage interaction.
local ok, failure = exports.sky_voice:setPlayerMegaphoneStation(playerId, "festival_stage")

-- Release either type from the same resource.
exports.sky_voice:setPlayerMegaphoneState(playerId, false)
```

The setters return `true` on success or `false, reason` on failure. `megaphone_range` means a numeric request is outside the configured range. `megaphone_busy` means another resource owns the player's amplification. `megaphone_station_busy` means another speaker holds the station in that bucket. `megaphone_station_range` means the player is outside its radius or requested instance.

<span id="enhanced-and-legacy"></span>

## Supported voice modes

All three modes support proximity, primary and secondary push-to-talk, private calls, server
mutes, megaphones and fixed microphones. The resource uses the same membership exports in each mode.

### FiveM Enhanced

- Cfx server-managed 3D proximity and channel permissions, with configurable interior room separation.
- Independent 2D or 3D settings for radio and calls. Two-dimensional audio is the default.
- Overall playback volume in FiveM. [Enhanced API](api/enhanced.md)

### FiveM Legacy

- Mumble voice targets and server-managed membership.
- Separate radio and call playback volume. The radio level covers both slots.
- Left, center or right per radio slot with `setr voice_useNativeAudio true`.
- Local range overrides, local player mute, configurable audio effects and room muffling with Native Audio. [Legacy API](api/legacy.md)

### TeamSpeak on Enhanced or Legacy

- Sky Voice TeamSpeak 3 plugin with proximity, radio and calls on either game edition.
- 2D or 3D channels, independent levels and output positions for the primary radio, secondary radio and calls.
- Phone and radio speakers for nearby players, as well as PA speaker groups for fixed microphones.
- GTA radio towers enabled by default, with direct-distance and global coverage also available.
- Signal readings, configurable audio filters and room, floor and vehicle acoustics. [TeamSpeak setup](teamspeak_plugin/SERVER_SETUP.md) · [TeamSpeak API](api/teamspeak.md)

Use the [voice mode comparison](api/shared.md#compare-voice-modes) to check which features your integration can use.

Windows b182 verified the Enhanced server range call with a numeric FiveM server ID and a float32 distance in metres. Lua returned 1 and JavaScript returned true on success. Legacy sets the local range with MumbleSetTalkerProximity. [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#channel-modes)

<span id="enhanced-radio-and-call-modes"></span>

### Enhanced and TeamSpeak radio and call modes

Set `Config.EnhancedChannels.Radio.Mode` and `Config.EnhancedChannels.Call.Mode` independently in [config.lua](sky_voice/config/config.lua), then restart `sky_voice`. The default `"non-spatial"` plays voice for channel members at any distance. Select `"spatial"` to position the voice at the speaker and limit reception to nearby members. Set that channel's `MaxDistance` in metres. FiveM uses the shorter of this value and the speaker's personal speaking range. Spatial calls are audible to nearby call participants. [FiveM proximity range](https://docs.fivem.net/natives/?_0xE7AC6D1B)

Server integrations can set the default for future rooms with `setDefaultChannelMode`. Use `setCallChannelMode(callId, "spatial", 12.0)` to switch an active call owned by your resource, or `setRadioChannelMode(channel, "spatial", 25.0)` for a radio frequency. Pass `"default"` to restore the current server default on a running channel.

![Integrations](assets/readme/integrations.svg)

## Integrations

Use `exports.sky_voice` for new radio, phone and dispatch integrations. Existing scripts can keep the documented `pma-voice`, `saltychat` and `yaca-voice` resource names. [Compatibility and migration](COMPATIBILITY.md) · [Provider API and cost comparison](COMPATIBILITY.md#compare-voice-providers)

### HUD and phone integrations

The [integration folder](integrations/README.md) contains adapter files and install guides for JG HUD, vms_hud, Tuff HUD, LB Phone, SD Phone and D-Phone Paid.

### Sky Voice API

- [Shared integration quick start](api/shared.md#quick-start) — One API for radio, phone, moderation and megaphones across all modes
- [Enhanced](api/enhanced.md) — FiveM server channels and 2D or 3D playback
- [Legacy](api/legacy.md) — Mumble targets, local playback volume, submixes and local range overrides
- [TeamSpeak](api/teamspeak.md) — Plugin state, radio coverage, speaker routing and TeamSpeak events

Declare `dependency "sky_voice"` in your integration's manifest. Assign channels from server Lua after authorizing access.

```lua
local function assignRadio(serverId)
    return exports.sky_voice:setPlayerRadio(serverId, 101)
end
```

Use `exports.sky_voice:getCapabilities()` on the client or server to decide which features your integration can offer on the active backend. [Feature flags and integration examples](api/shared.md#feature-availability)

Sky Phone and Sky Base use these flags for supported controls. Use the full API below when building your own integration.

[API documentation on Sky Systems](https://www.sky-systems.net/docs/scripts/voice-system/api)

### Voice state

Use [the shared state reference](api/shared.md#voice-state) for the player's current range, channels, device speakers and TeamSpeak connection.

### Initialization errors

See [initialization errors](api/shared.md#initialization-errors) and the [TeamSpeak player setup](teamspeak_plugin/README.md#player-setup).

## Events

### Sky Voice client events

Start with [shared client events](api/shared.md#client-events) and [shared server events](api/shared.md#server-events). The backend pages include [Legacy local mode events](api/legacy.md#client-events), [Enhanced state examples](api/enhanced.md#client-events) and [TeamSpeak status and signal events](api/teamspeak.md#client-events).

### Radio access checks

See [register a check for a frequency](api/shared.md#radio).

## Player state bags

See [player state bags](api/shared.md#player-state-bags) for replicated values and the Legacy and TeamSpeak-specific fields.

## Community and license

[Code of Conduct](CODE_OF_CONDUCT.md) · [Contributing](CONTRIBUTING.md) · [GPL-3.0 license](LICENSE) · [Security](SECURITY.md)
