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

**Jump to** [Player and admin settings](#in-game-settings) · [Megaphones and microphones](#megaphones-and-microphones) · [Compare editions](#enhanced-and-legacy) · [Integrations](#integrations)

Configure speaking ranges in-game, listen on a second radio channel and set up fixed microphones for events.

![Server setup](assets/readme/server-setup.svg)

## Installation

1. Download `sky_voice-<version>.zip` from the **Assets** of a [GitHub release](https://github.com/sky-systems/sky_voice/releases) or use **Code → Download ZIP** in this repository. Extract the archive and copy its inner `sky_voice` folder into your FiveM resources. Both archives include the UI.
2. Enable OneSync and disable other voice managers, including built-in voice in resources such as vMenu. If you're replacing pma-voice, move its original folder outside the active resources directory and remove its startup entry.
3. Add the native block for your edition to `server.cfg`. To move voice traffic to another machine, use the [external voice server setup](#external-voice-servers). For the optional plugin, follow the [TeamSpeak 3 setup](teamspeak_plugin/README.md).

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

Starting with 1.0.1, the server checks [GitHub Releases](https://github.com/sky-systems/sky_voice/releases/latest) once at resource startup. If a newer stable version is available, the server console shows both versions and the download link. Updates are installed manually.

### External voice servers

Keep `Config.Provider = "native"`. Use a separate voice host for each game server. Replace the example addresses with addresses reachable by the connecting clients or servers.

#### Legacy with external Mumble

On the **voice host**, run a separate Legacy FXServer with Mumble enabled. Add `set mumble_allowExternalConnections true` to its `server.cfg`. Make its voice port reachable by players. If you also install Sky Voice there, you can add `set voice_externalDisallowJoin 1` before `ensure sky_voice` to reject game joins. **Use that switch only on the dedicated host.**

On the **game server**, use the same replicated settings as pma-voice. Supply the hostname or IP address and port separately.

```cfg
setr voice_useSendingRangeOnly true
setr voice_externalAddress "voice.example.com"
setr voice_externalPort 30120
ensure sky_voice
```

Changing the pair reconnects Legacy clients and restores their voice routes. To switch back, set `voice_externalAddress` to `""` and `voice_externalPort` to `0` with `setr`. Invalid pairs leave the previous selection in place. Check F8 for configuration errors and verify that the voice host receives the connections. The external server address is public to players.

On an external Legacy host, Sky Voice applies server mutes through the client's transmit target. The game server's built-in Mumble mute only controls its own voice server.

#### Enhanced with a Cfx voice gateway

Cfx marks [external voice hosting](https://docs.fivem.net/docs/scripting-manual/voice/#external-voice-server) as experimental. Use matching server license keys on both FXServer instances. Keep the keys in their server configs. The game server manages channels, range and mutes.

On the **game server** (`192.0.2.10`), replace `voice_internal` with `voice_external_connect`. Leave the Legacy Mumble settings out.

```cfg
set sv_voiceChat true
setr sv_mumble false
voice_external_connect 0.0.0.0:30122 192.0.2.20:30123
ensure sky_voice
```

On the **voice host** (`192.0.2.20`), point the second argument back to the game server's gateway. Only the game server needs Sky Voice.

```cfg
voice_external_host 0.0.0.0:30123 192.0.2.10:30122
```

Restart both instances after changing the gateway configuration. Check proximity with two players, then move out of speaking range and check radio and phone audio. To return to internal voice, restore `voice_internal` in the game server's config and restart it.

## In-game settings

| Action | `Config.Commands` key | Default command | Default control |
| --- | --- | --- | --- |
| Open or close Voice Settings | `Settings` | `voice_settings` | — |
| Open Voice Management | `Admin` | `voice_admin` | `sky_voice.admin` |
| Cycle speaking range | `Cycle` | `voice_cycle` | **F11** |
| Primary radio push-to-talk | `Radio` | `+voice_radio` / `-voice_radio` | **Left Alt** |
| Set radio and call playback volume on Legacy | `Volume` | `voice_volume <percent>` | — |
| Set microphone audio intent on Legacy | `Intent` | `voice_intent speech` or `voice_intent music` | — |
| Toggle a server mute | `Mute` | `voice_mute <serverId> [seconds] [reason...]` | Server console or authorized player |
| Place or remove a temporary microphone | `Microphone` | `voice_microphone place [profile]` or `voice_microphone remove` | `sky_voice.admin` |

Set the names under `Config.Commands` without the chat slash. The radio binding adds `+` for press and `-` for release. Both bindings have a **Voice** prefix in FiveM's key bindings. If you rename a command with a custom key binding, bind the new action in FiveM. [Shared commands](sky_voice/config/config.lua) · [TeamSpeak controls](teamspeak_plugin/README.md#controls)

`/voice_mute 42 300 Repeated microphone spam` mutes player 42 for five minutes. The mute notice shows the duration and reason. Omit the seconds to use the 15-minute default, or use `0` for an indefinite mute. Run `/voice_mute 42` again to unmute the player.

The voice HUD shows your speaking mode, effective distance and active radio or call connections on both editions. Its bars animate green when you speak and turn red when the game or server reports that voice is blocked. Under **Personal → HUD**, choose the visibility and position of the range HUD and mute notice. Changes are saved on your client. **Reset** restores the server defaults.

**Personal** lets players pick a speaking range. On Legacy, the menu also offers separate radio and call volume sliders. The radio slider covers both the primary and secondary channel. With `setr voice_useNativeAudio true`, players can set each radio output to Left, Center or Right. Both default to Center, which uses the regular radio mix and any configured radio effect. Left and Right use dedicated Sky Voice submixes.

On Enhanced, the **Radio reception** switches control reception for the primary and secondary radio separately. Push-to-talk on the primary channel, proximity chat and calls continue to work. The native voice API exposes a receive on/off state per channel. Voice playback level is set in FiveM. Personal audio preferences are saved on the client. [Cfx voice channels](https://docs.fivem.net/docs/scripting-manual/voice/#setplayerdeafinvoicechannel)

The menu shows read-only FiveM voice and microphone settings when the client exposes them. Radio integrations assign channels through the [Sky Voice API](#sky-voice-api).

**Voice Management** appears for players with the `sky_voice.admin` ACE. Open it directly with `/voice_admin` or select the Administration tab in Voice Settings. Admins can add, rename and remove speaking ranges and select a default. The server keeps the saved profile across restarts. It rounds distances to 0.1 m and sorts presets by distance. Each distance must be unique. Players keep their selected preset when it is renamed or moves in the list. Removing it selects the default for affected players.

Set `Config.allow_ingame_range_edit = false` to manage the presets and default entirely through `Config.modes` and `Config.default_mode`. Restart `sky_voice` to apply the change. Players can still select a preset. Setting the switch back to `true` restores any saved Voice Management profile.

### Permissions

| ACE | Grants |
| --- | --- |
| `sky_voice.admin` | Manage enabled speaking range presets and place or remove temporary microphones. |
| `sky_voice.radio.<channel>` | Join a restricted radio channel from the client when `Config.allow_radio_ace = true`. A registered channel check takes precedence. |
| `command.voice_mute` | Run the default mute command as a player. After renaming `Config.Commands.Mute`, grant `command.<newName>`. The mute defaults to 900 seconds. Use `0` for a mute without a timer. |

```cfg
add_ace group.admin sky_voice.admin allow
add_ace group.admin command.voice_mute allow
```

Radio channels up to `99` are public by default. A public limit of `0` requires authorization for every client join. Lowering the limit removes members who joined without a trusted assignment and no longer meet the access rules.

Server-side radio assignments can use your script's own authorization. To allow direct client joins through frequency ACEs, set `Config.allow_radio_ace = true` and grant the relevant permission, for example `add_ace group.police sky_voice.radio.101 allow`.

### Configuration

Edit the defaults in [config/config.lua](sky_voice/config/config.lua). When in-game editing is enabled, a saved server profile takes precedence for the presets and default selection. A saved public radio limit takes precedence over the file default in both modes. The admin API can replace that value when profile editing is enabled.

| Option | Default | Use |
| --- | --- | --- |
| `VoiceBitrate` | `64000` | Voice encoding bitrate in bits per second on Legacy and Enhanced. |
| `RangeHud.Enabled` | `true` | Default visibility of the speaking range HUD. |
| `RangeHud.Position` | `"bottom-right"` | Default position of the speaking range HUD. |
| `MuteHud.Enabled` | `true` | Default visibility of the mute notice with the duration and reason. |
| `MuteHud.Position` | `"top-center"` | Default position of the mute notice. |
| `allow_ingame_range_edit` | `true` | Allow admins to edit speaking range presets and their default in Voice Management. |
| `modes` | Whisper 1.5 m, Normal 5 m, Shouting 12 m | Presets with a stable `name`, `distance` in metres and an optional display `label`. |
| `default_mode` | `2` | One-based index of the default preset. |
| `max_modes` | `16` | Maximum number of presets in a server profile. Also caps the number of local pma preset edits. |
| `max_proximity_distance` | `50.0` | Maximum distance in metres for configured presets and server overrides. The minimum is 0.5 m. |
| `public_radio_limit` | `99` | Upper limit for public client joins. Registered channel checks still apply. |
| `allow_radio_ace` | `false` | Allow frequency ACEs to grant access to restricted client joins. |
| `max_radio_channel` | `9999` | Maximum radio channel number. Players can use decimal frequencies from `0.001`. |
| `mode_key` and `radio_key` | `F11` and `LMENU` | Default bindings for range cycling and radio push-to-talk. |
| `legacy_interval_ms` | `200` | Refresh interval for Legacy proximity targets. |
| `allow_client_calls` | `false` | Allow clients to join calls in a shared client-managed namespace. Use this for phone scripts that manage call authorization on the client. |

Both HUD elements accept `top-left`, `top-center`, `top-right`, `center-left`, `center`, `center-right`, `bottom-left`, `bottom-center`, or `bottom-right`.

Start with **64 kbit/s** on both editions. If players hear dropouts or choppy voice, try `Config.VoiceBitrate = 48000` and restart `sky_voice`. Voice Settings displays the value FiveM received. Set `Config.VoiceBitrate = false` to manage `voice_inBitrate` through `server.cfg`. [FiveM voice bitrate](https://docs.fivem.net/docs/client-manual/console-commands/#voice_inbitrate)

Set client convars in `server.cfg` before `ensure sky_voice`.

| Replicated convar | Use |
| --- | --- |
| `setr sky_voice_locale de` | Set the language of Voice Settings, HUD notices, and command suggestions. The default is `en`. [Translations](sky_voice/config/locales) |
| `setr voice_inBitrate 64000` | Set the server's voice bitrate when `Config.VoiceBitrate` is set to `false`. |
| `voice_defaultCycle` and `voice_defaultRadio` | Override the default key bindings from the Lua config. |
| `setr voice_enableUi 0` | Start with the speaking range HUD hidden. Players can change this in Voice Settings. |
| `voice_enableProximityCycle` and `voice_enableRadioAnim` | Set either to `0` to disable range cycling or the radio animation, respectively. Both default to `1`. |
| `voice_allowSetIntent` | Set to `0` to disable `voice_intent` on Legacy. Defaults to `1`. |
| `setr voice_useNativeAudio true` | Enable native audio on Legacy when using Mumble submixes. [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#submixes) |

Use the same locale codes as Sky Jobs Base. Voice System supports `ar`, `cn`, `cz`, `de`, `en`, `es`, `fi`, `fr`, `hu`, `it`, `nl`, `pl`, `pt`, `rs`, `ru`, `se`, and `sl`.

## Megaphones and microphones

Configure speaking distances under `Config.Megaphone.Profiles`. The shipped profiles are `megaphone` at 35 m and `microphone` at 80 m. The speaker uses their usual voice input. An explicit server proximity override takes precedence. Turning off amplification restores the effective range for the player's current settings.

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

## Enhanced and Legacy

Enhanced uses Cfx 3D proximity channels and defaults to 2D channels for radio and calls. Legacy uses Mumble voice targets. [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#channel-modes)

✅ Supported · ❌ Unavailable · — Not applicable

| Feature | Enhanced | Legacy |
| --- | :---: | :---: |
| Proximity voice, radio and phone calls | ✅ | ✅ |
| Secondary radio reception | ✅ | ✅ |
| Megaphones, fixed microphones and server mute | ✅ | ✅ |
| Cfx server-managed voice channels | ✅ | ❌ |
| Independent radio receive switches on supported builds | ✅ | ❌ |
| Separate radio and call volume | ❌ | ✅ |
| Per-radio left/right output with native audio | ❌ | ✅ |
| Mumble submixes and local speaker mute | ❌ | ✅ |
| Server range native verified on Windows b182 | ✅ | — |

<details>
<summary>Speaking range and channel details</summary>

On Windows b182, `SetPlayerVoiceProximityRange(serverId, range)` accepted an integer or numeric string server ID and a `float32` distance in metres. Successful calls returned `1` in Lua and `true` in JavaScript. Legacy sets the range client-side with `MumbleSetTalkerProximity`.

Sky Voice checks radio and call access on both editions. On Enhanced, Cfx enforces channel membership and transmit permissions. The 2D channel API provides a per-channel receive toggle, and FiveM controls overall voice playback volume. Cfx has described receiver-side gain and positioning as part of a future client voice API. Legacy routes left/right radio output through Mumble submixes with `setr voice_useNativeAudio true`. [Cfx voice API](https://docs.fivem.net/docs/scripting-manual/voice/#channel-modes) · [Cfx discussion](https://github.com/citizenfx/rfc/discussions/263)

</details>

### Enhanced radio and call modes

Set `Config.EnhancedChannels.Radio.Mode` and `Config.EnhancedChannels.Call.Mode` independently in [config.lua](sky_voice/config/config.lua), then restart `sky_voice`. The default `"non-spatial"` plays voice for channel members at any distance. Select `"spatial"` to position the voice at the speaker and limit reception to nearby members. Set that channel's `MaxDistance` in metres. FiveM uses the shorter of this value and the speaker's personal speaking range. Spatial calls are audible to nearby call participants. [FiveM proximity range](https://docs.fivem.net/natives/?_0xE7AC6D1B)

Server integrations can set the default for future rooms with `setDefaultChannelMode`. Use `setCallChannelMode(callId, "spatial", 12.0)` to switch an active call owned by your resource, or `setRadioChannelMode(channel, "spatial", 25.0)` for a radio frequency. Pass `"default"` to restore the current server default on a running channel.

![Integrations](assets/readme/integrations.svg)

## Integrations

Use the Sky Voice API for radio, phone or dispatch scripts. Existing integrations can use the pma-voice exports or SaltyChat client events.

| Interface | Enhanced | Legacy |
| --- | :---: | :---: |
| [Sky Voice API](#sky-voice-api) | ✅ | ✅ |
| [pma-voice radio and call exports](COMPATIBILITY.md#pma-voice-exports) | ✅ | ✅ |
| [SaltyChat client events](COMPATIBILITY.md#saltychat-events) | ✅ | ✅ |
| [Mumble controls and submix exports](COMPATIBILITY.md#legacy-proximity-mute-and-submixes) | ❌ | ✅ |

### Sky Voice API

Add the dependency in your resource's `fxmanifest.lua`.

```lua
dependency 'sky_voice'
```

Call `exports.sky_voice` with the player's FiveM server ID after your script authorizes radio access.

```lua
local ok, reason = exports.sky_voice:setPlayerRadio(serverId, 101)
if not ok then
    print("Radio assignment failed", reason)
end
```

[Voice state](#voice-state) · [Event examples](#events)

<details>
<summary>Client and server export reference</summary>

#### Client exports

| Export | Returns |
| --- | --- |
| `getVoiceState()` | A copy of the local player's [voice state](#voice-state), or `nil` before the first state update. |
| `getRadioCommand()` | The configured push-to-talk command with its `+` prefix. The corresponding `-` command releases push-to-talk. |

See [client event examples](#sky-voice-client-events) for reading the initial state and listening for updates.

#### Server exports

| Export | Use |
| --- | --- |
| `getPlayerVoiceState(serverId)` | Read the player's [voice state](#voice-state). Returns `nil` if the server has no active voice state for that player. |
| `setPlayerRadio(serverId, channel)` | Assign a radio channel or pass `0` to leave. A server assignment can bypass the public limit and ACE lookup. Registered channel checks still apply. |
| `setPlayerSecondaryRadio(serverId, channel)` | Listen on a second radio channel on Legacy or Enhanced. Pass `0` to leave. Registered channel checks apply. Assigning this frequency as the primary channel clears the secondary slot. |
| `setPlayerCall(serverId, callId)` | Assign a call or pass `0` to leave a call owned by the caller. Use the same positive ID for all participants and assign them from the same resource. |
| `setPlayerCallMuted(serverId, muted)` | Change the participant's microphone state for the call owned by the invoking resource. Reception, proximity and radio stay available. |
| `setDefaultChannelMode(kind, mode, maxDistance?)` | Set the mode for new Enhanced `radio` or `call` channels. Use `"non-spatial"` or `"spatial"`. |
| `setRadioChannelMode(channel, mode, maxDistance?)` | Switch an active Enhanced radio frequency. Use `"default"` to restore the server default. |
| `setCallChannelMode(callId, mode, maxDistance?)` | Switch an active Enhanced call owned by the caller. Use `"default"` to restore the server default. |
| `setPlayerMuted(serverId, muted, seconds?, moderator?, reason?)` | Set the server mute. `seconds` defaults to `0` for an indefinite mute and supports timed mutes up to 86,400 seconds. Pass an optional reason of up to 160 characters for the mute notice. `moderator` is forwarded to the mute event. |
| `setPlayerProximityOverride(serverId, range?)` | Set a speaking distance in metres between 0.5 and `max_proximity_distance`. Pass `nil` to restore the active amplifier or selected preset. |
| `setPlayerMegaphone(serverId, profileOrDistance?)` | Apply a named portable profile or a numeric distance between 0.5 m and `Config.Megaphone.MaxCustomDistance`. Older calls can still pass `nil` or `false` to release amplification. |
| `setPlayerMegaphoneState(serverId, enabled, profileOrDistance?)` | Pass `false` to release this resource's portable profile or station. For `true`, pass a profile name or a numeric distance. |
| `setPlayerMegaphoneStation(serverId, stationId)` | Use a fixed microphone while the player is within its configured radius and routing bucket. |
| `getMegaphoneStations()` | Get permanent and temporary stations by ID with `position`, `radius`, `bucket`, `profile` and `interact`. |
| `getPlayersInRadioChannel(channel, includeListeners?)` | Returns a map of primary members by server ID with their transmitting status. Pass `true` to include receive-only listeners with a `false` value. An empty or unknown channel yields an empty table. |
| `addChannelCheck(channel, callback)` | Register the access check for a radio channel. The callback receives the joining server ID. A truthy result grants access, including for server assignments. |
| `removeChannelCheck(channel)` | Remove the calling resource's channel check and reapply the channel's access rules. |

Channel assignments, server mute and server proximity setters return `true` on success or `false, reason` on failure. Common failures include `invalid_setting` for bad input, `radio_denied` for a failed channel check, `call_busy` when a different resource or the client owns the current call, and `capacity` when Enhanced cannot allocate a channel. Radio also returns `slow_down` if the assignment or its channel check changes during the request.

For example, `exports.sky_voice:setPlayerSecondaryRadio(serverId, 102)` lets a player monitor channel 102 while PTT stays on their primary channel. A secondary assignment to the active primary channel returns `false, "radio_same_channel"`.

Server assignments can use private channel IDs above `Config.max_radio_channel`, up to `2147483647`. Client channel requests remain within the configured frequency range.

Use positive call IDs up to `2147483647`. Call IDs are scoped to the assigning resource. The server clears its calls when that resource stops. When `allow_client_calls` is enabled, clients can request positive IDs in their own shared namespace. Clients can request `0` to leave their current call with either setting.

Assign both participants after they accept the call.

```lua
local voice = exports.sky_voice

local function connectCall(callerId, recipientId, callId)
    local ok, reason = voice:setPlayerCall(callerId, callId)
    if not ok then return false, reason end

    ok, reason = voice:setPlayerCall(recipientId, callId)
    if not ok then
        voice:setPlayerCall(callerId, 0)
        return false, reason
    end

    return true
end
```

##### Radio access checks

Only one check is active per radio channel. The resource that registered it can remove it, and stopping that resource removes its checks.

```lua
exports.sky_voice:addChannelCheck(101, function(serverId)
    return IsPlayerAceAllowed(serverId, "sky_voice.radio.101")
end)
```

`addChannelCheck` returns `false, "invalid_setting"` for invalid input and no value on success. `removeChannelCheck` returns no value.

</details>

### Voice state

| Field | Value |
| --- | --- |
| `backend` | `"legacy"`, `"enhanced"` or `"teamspeak"`. |
| `mode` and `mode_name` | One-based server preset index and stable preset name. |
| `distance` | Speaking distance in metres from the server preset or override. |
| `proximity_overridden` | Boolean indicating a server-side distance override. |
| `proximity_ready` | On Enhanced, whether the player has joined the proximity channel for their current routing bucket. A failed transfer retries automatically. |
| `radio`, `secondary_radio` and `call` | Primary radio, secondary radio and call channel IDs. `0` means the player has no channel of that type. |
| `radio_receive` | On supported Enhanced builds and in TeamSpeak mode, a table with boolean `radio` and `secondary_radio` receive preferences. |
| `call_muted` | Whether the player's microphone is muted for their active call. |
| `transmitting` | Boolean indicating server-confirmed primary radio push-to-talk. |
| `teamspeak_connected` and `secondary_transmitting` | Active plugin link and secondary radio PTT in TeamSpeak mode. |
| `muted` | Server mute flag. |
| `mute_duration` | Applied mute duration in seconds, or `0` for an indefinite mute. Present while muted. |
| `mute_reason` | Reason for the active server mute, if supplied. |
| `megaphone` | Active megaphone or microphone profile, or `"custom"` for a numeric range. Omitted while inactive. |
| `megaphone_station` | ID of the active fixed microphone, if any. |
| `interactive_station` | ID of the active microphone controlled by the resource's built-in world interaction. |
| `bucket` | Current OneSync routing bucket. |
| `error` | An [initialization error](#initialization-errors) when the client cannot initialize voice. |
| `error_detail` | Optional reason for `voice_conflict` in TeamSpeak mode. `saltychat_active`, `yaca_active` or `teamspeak_native_conflict`. |

On Legacy, local pma distance overrides and mode lists take precedence in the client. Read `LocalPlayer.state.proximity` for the effective local range.

### Initialization errors

| Code | Meaning |
| --- | --- |
| `voice_conflict` | Another voice provider is running or Enhanced's native voice is enabled in the TeamSpeak profile. |
| `voice_disabled` | Server voice chat is disabled on Enhanced. |
| `mumble_enabled` | Enhanced is using Mumble compatibility. |
| `artifact_unsupported` | The server artifact lacks the required Enhanced voice natives. |
| `capacity` | Enhanced could not allocate a proximity channel for the player. The client retries during setup. |
| `not_ready` | The voice session is still connecting. The client retries automatically. Reopen Voice Settings to retry if the notice persists. |

## Events

The events below belong to the FiveM resource and apply to both voice providers. See [TeamSpeak-only events and exports](teamspeak_plugin/README.md#teamspeak-only-api) for plugin connection, microphone and output state.

### Sky Voice client events

Register these listeners in a client script that depends on `sky_voice`.

```lua
local function showVoiceState(state)
    if not state or state.error then return end

    local proximity = LocalPlayer.state.proximity
    local distance = proximity and proximity.distance or state.distance
    print(("Radio %s, range %.1f m"):format(state.radio, distance))
end

AddEventHandler("sky_voice:stateChanged", showVoiceState)
showVoiceState(exports.sky_voice:getVoiceState())

AddEventHandler("sky_voice:profileChanged", function()
    print("Server voice profile received")
end)

AddEventHandler("sky_voice:localModesChanged", function()
    print("Legacy local presets or range override changed")
end)

AddEventHandler("sky_voice:adminChanged", function(readId)
    -- readId is present for an explicit administration read.
    print("Voice administration updated", readId)
end)
```

<details>
<summary>Sky Voice transport and NUI</summary>

Sky Voice uses this transport for synchronization, push-to-talk and its settings menu. Resource integrations use the [Sky Voice API](#sky-voice-api) and the local client events above.

#### Client requests

Each call below belongs in its own action handler. The server echoes the request ID for settings and profile saves so the client can match the response.

```lua
-- Initial sync. The preferred preset and Enhanced reception settings are optional.
TriggerServerEvent("sky_voice:ready", 2, { radio = true, secondary_radio = true })

-- Choose preset 2, join radio 101 or leave the active call with 0.
TriggerServerEvent("sky_voice:settings", 1, "mode", 2)
TriggerServerEvent("sky_voice:settings", 2, "radio", 101)
TriggerServerEvent("sky_voice:settings", 3, "call", 0)

-- Enhanced reception. The slot is "radio" or "secondary_radio".
TriggerServerEvent("sky_voice:settings", 4, "radio_receive", { slot = "secondary_radio", enabled = false })

-- Send true on press and false on release.
TriggerServerEvent("sky_voice:ptt", true)
TriggerServerEvent("sky_voice:ptt", false)

-- Read the admin profile with an optional read ID.
TriggerServerEvent("sky_voice:admin:read", 1)

-- Save edits using the current revision when in-game range editing is enabled.
local function saveVoiceProfile(requestId, profile)
    TriggerServerEvent("sky_voice:admin:save", requestId, {
        revision = profile.revision,
        modes = profile.modes,
        default_mode = profile.default_mode,
        public_radio_limit = profile.public_radio_limit -- Optional. Omit to keep the current policy.
    })
end
```

#### Client listeners for server messages

```lua
RegisterNetEvent("sky_voice:state", function(state, requestId, failure)
    if source ~= 65535 then return end
    print("Voice state received", state.backend, requestId, failure)
end)

RegisterNetEvent("sky_voice:profile", function(profile)
    if source ~= 65535 then return end
    print("Voice profile received", profile.revision, profile.default_mode)
end)

RegisterNetEvent("sky_voice:admin:state", function(profileOrFalse, requestId, failure, readId)
    if source ~= 65535 then return end
    print("Admin profile available", profileOrFalse ~= false, requestId, failure, readId)
end)

-- Legacy audio rosters and secondary radio snapshots on either edition.
RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 then return end
    for serverId, active in pairs(members) do
        print("Roster member", kind, room, serverId, active)
    end
end)

RegisterNetEvent("sky_voice:member", function(kind, room, serverId, active)
    if source ~= 65535 then return end
    -- active is nil when a member leaves. A false value means the member is idle.
    print("Voice member update", kind, room, serverId, active)
end)
```

#### NUI callbacks

```js
async function postVoice(route, payload = {}) {
    const response = await fetch(`https://${GetParentResourceName()}/${route}`, {
        method: "POST",
        headers: { "Content-Type": "application/json; charset=UTF-8" },
        body: JSON.stringify(payload)
    });
    return response.json();
}

// Examples for separate events in the settings menu.
// await postVoice("ready");
// await postVoice("close");
// await postVoice("change", { kind: "mode", value: 2 });
// await postVoice("change", { kind: "hud", value: { key: "range_enabled", value: true } });
// await postVoice("change", { kind: "admin", value: profile });
// await postVoice("change", { kind: "radio_receive", value: { slot: "radio", enabled: true } });
// await postVoice("volume", { kind: "call", value: 80 });
// await postVoice("radioOutput", { kind: "secondary_radio", value: "right" });
```

`volume` accepts `radio` or `call` and a percentage from 0 to 100 on Legacy. `radioOutput` accepts `radio` or `secondary_radio` and `left`, `center` or `right` on Legacy with native audio enabled.

#### Messages received in the browser

```js
window.addEventListener("message", ({ data }) => {
    switch (data?.action) {
        case "sky_voice:settings":
            console.log("Voice settings", data.open, data.state, data.labels);
            break;
        case "sky_voice:rangeHud":
            console.log("Voice HUD", data.visible, data.label, data.distance, data.radio, data.secondary_radio, data.call);
            break;
        case "sky_voice:muteHud":
            console.log("Mute notice", data.visible, data.position, data.duration, data.reason, data.labels);
            break;
        case "sky_voice:radioClick":
            console.log("Radio click", data.active, data.volume);
            break;
    }
});
```

Mute duration is in seconds. Radio click volume runs from 0 to 1.

</details>

## Player state bags

Read `LocalPlayer.state` for the local client or `Player(serverId).state` on the server. Use exports for radio, call and mute assignments.

| Key | Value |
| --- | --- |
| `proximity` | Effective client range as `{ index, distance, mode }`. `index` is one-based, `distance` is in metres and `mode` is the display label, including `"Custom"` for overrides. |
| `radioChannel` and `callChannel` | Current channel IDs, or `0` when the player has no channel of that type. |
| `radioActive` | Boolean indicating radio transmission. |
| `muted` | Boolean indicating a server mute. |
| `disableRadio` | Integer bitmask. `0` allows radio push-to-talk when other checks pass. |
| `voiceIntent` | `"speech"` by default. The Legacy `voice_intent` command can set `"speech"` or `"music"`. |
| `assignedChannel` | Default per-player Mumble channel, set to the player's server ID on Legacy. |
| `radio`, `call`, `click_on`, `click_off` | Local volume preferences as percentages. |

Sky Voice also reads `isDead` to block local radio push-to-talk. On Legacy, it reads `disableProximity` to skip proximity targeting and `submix` to choose a registered custom effect for nearby voices.

## Community and license

[Code of Conduct](CODE_OF_CONDUCT.md) · [Contributing](CONTRIBUTING.md) · [GPL-3.0 license](LICENSE) · [Security](SECURITY.md)
