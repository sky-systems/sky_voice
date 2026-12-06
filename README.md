# Sky Voice

Standalone voice for **FiveM Legacy and Enhanced** with proximity chat, radio push-to-talk and phone channels. Players open Voice Settings with `/voice_settings`. Admins open Voice Management with `/voice_admin`. Radio and phone integrations can use the pma API under `sky_voice` or `pma-voice`.

[Edition comparison](#legacy-and-enhanced) · [Installation](#installation) · [Settings](#in-game-settings) · [Megaphones and microphones](#megaphones-and-microphones) · [Sky Voice API](#sky-voice-api) · [pma-voice compatibility](#pma-voice-compatibility) · [SaltyChat events](#saltychat-events) · [Events](#events) · [State bags](#player-state-bags)

## Legacy and Enhanced

| Feature | FiveM Legacy | FiveM Enhanced |
| --- | --- | --- |
| Voice backend | Built-in Mumble | Cfx's native voice server |
| Proximity | Mumble voice targets | Server-managed 3D spatial channels |
| Speaking range | Client-side `MumbleSetTalkerProximity` | Server-side `SetPlayerVoiceProximityRange(serverId, range)`. **Verified on Windows b182** with an integer or numeric string server ID and a `float32` range in metres. Valid calls returned `1` in Lua and `true` in JavaScript. |
| Megaphones and microphones | Temporary extension of Mumble proximity | Temporary extension of the player's spatial voice range |
| Two-player proximity listening test | — | **Open** |
| Radio and calls | Mumble voice targets | Server-managed 2D channels |
| Channel access | Sky Voice checks radio and call access | Sky Voice checks radio and call access. Cfx enforces membership and transmit permissions. |
| Playback volume | Call slider and separate API controls for radio and calls | FiveM's global voice volume |
| Local speaker mute and submix overrides | Available through Mumble | — |
| Server mute | Mumble mute | Cfx channel mute |

On Enhanced, nearby voices play in 3D at the speaker's position. Radio and calls use 2D channels so members can hear each other across the map. [Cfx voice channels](https://docs.fivem.net/docs/scripting-manual/voice/#channel-modes)

## Installation

1. Place the folder containing `fxmanifest.lua` in your server's resources as `sky_voice`.
2. Enable OneSync and disable other voice managers, including built-in voice in resources such as vMenu. If you're replacing pma-voice, move its original folder outside the active resources directory and remove its startup entry.
3. Add the block for your edition to `server.cfg`.

### Legacy

```cfg
setr voice_useSendingRangeOnly true
ensure sky_voice
```

### Enhanced

Use an artifact that includes the November 11, 2026 voice API update or later. [Cfx patch notes](https://github.com/citizenfx/rfc/discussions/627)

```cfg
set sv_voiceChat true
setr sv_mumble false
voice_internal
ensure sky_voice
```

Once connected, enable voice chat and select your microphone in FiveM's settings.

When updating a running server, run `refresh` before restarting `sky_voice` so clients receive any new files listed in the resource manifest.

## In-game settings

| Action | `Config.Commands` key | Default command | Default control |
| --- | --- | --- | --- |
| Open or close Voice Settings | `Settings` | `voice_settings` | — |
| Open Voice Management | `Admin` | `voice_admin` | `sky_voice.admin` |
| Cycle speaking range | `Cycle` | `voice_cycle` | **F11** |
| Radio push-to-talk | `Radio` | `+voice_radio` / `-voice_radio` | **Left Alt** |
| Set radio and call playback volume on Legacy | `Volume` | `voice_volume <percent>` | — |
| Set microphone audio intent on Legacy | `Intent` | `voice_intent speech` or `voice_intent music` | — |
| Toggle a server mute | `Mute` | `voice_mute <serverId> [seconds] [reason...]` | Server console or authorized player |

Set the names under `Config.Commands` without the chat slash. The radio binding adds `+` for press and `-` for release. Both bindings have a **Voice** prefix in FiveM's key bindings. If you rename a command with a custom key binding, bind the new action in FiveM. [Command configuration](config/config.lua)

`/voice_mute 42 300 Repeated microphone spam` mutes player 42 for five minutes. The mute notice shows the duration and reason. Omit the seconds to use the 15-minute default, or use `0` for an indefinite mute. Run `/voice_mute 42` again to unmute the player.

The speaking range HUD shows your current mode and distance on Legacy and Enhanced, including custom ranges and megaphones. Its bars animate green when you speak and turn red when the game or server reports that voice is blocked. Under **Personal → HUD**, choose the visibility and position of the range HUD and mute notice. Changes are saved on your client. **Reset** restores the server defaults.

**Personal** lets players pick a speaking range and adjust call volume on Legacy. Sky Voice saves both locally. The menu shows read-only FiveM voice and microphone settings when the client exposes them. Radio integrations handle channel selection through the [Sky Voice API](#sky-voice-api).

**Voice Management** appears for players with the `sky_voice.admin` ACE. Open it directly with `/voice_admin` or select the Administration tab in Voice Settings. Admins can add, rename and remove speaking ranges and select a default. The server keeps the saved profile across restarts. It rounds distances to 0.1 m and sorts presets by distance. Each distance must be unique. Players keep their selected preset when it is renamed or moves in the list. Removing it selects the default for affected players.

### Permissions

| ACE | Grants |
| --- | --- |
| `sky_voice.admin` | Open Administration and save the voice profile. |
| `sky_voice.radio.<channel>` | Join a specific restricted radio channel. A registered channel check takes precedence. |
| `command.voice_mute` | Run the default mute command as a player. After renaming `Config.Commands.Mute`, grant `command.<newName>`. The mute defaults to 900 seconds. Use `0` for a mute without a timer. |

```cfg
add_ace group.admin sky_voice.admin allow
add_ace group.admin command.voice_mute allow
add_ace group.police sky_voice.radio.101 allow
```

Radio channels up to `99` are public by default. A public limit of `0` requires authorization for every channel. Lowering the limit removes members who joined without a trusted assignment and no longer meet the access rules.

### Configuration

Edit the defaults in [config/config.lua](config/config.lua). A saved server profile takes precedence for the presets and their default selection. Edit those values in Administration. An existing public radio limit saved in a server profile also takes precedence over the file default. The admin API can replace that value.

| Option | Default | Use |
| --- | --- | --- |
| `VoiceBitrate` | `64000` | Voice encoding bitrate in bits per second on Legacy and Enhanced. |
| `RangeHud.Enabled` | `true` | Default visibility of the speaking range HUD. |
| `RangeHud.Position` | `"bottom-right"` | Default position of the speaking range HUD. |
| `MuteHud.Enabled` | `true` | Default visibility of the mute notice with the duration and reason. |
| `MuteHud.Position` | `"top-center"` | Default position of the mute notice. |
| `modes` | Whisper 1.5 m, Normal 5 m, Shouting 12 m | Presets with a stable `name`, `distance` in metres and an optional display `label`. |
| `default_mode` | `2` | One-based index of the default preset. |
| `max_modes` | `16` | Maximum number of presets in a server profile. Also caps the number of local pma preset edits. |
| `max_proximity_distance` | `50.0` | Maximum distance in metres for configured presets and server overrides. The minimum is 0.5 m. |
| `public_radio_limit` | `99` | Highest radio channel players can join without a channel-specific ACE. Registered checks still apply. |
| `max_radio_channel` | `9999` | Maximum radio channel number. Players can use decimal frequencies from `0.001`. |
| `mode_key` and `radio_key` | `F11` and `LMENU` | Default bindings for range cycling and radio push-to-talk. |
| `legacy_interval_ms` | `200` | Refresh interval for Legacy proximity targets. |
| `allow_client_calls` | `false` | Allow clients to join calls in a shared client-managed namespace. Use this for phone scripts that manage call authorization on the client. |

Both HUD elements accept `top-left`, `top-center`, `top-right`, `center-left`, `center`, `center-right`, `bottom-left`, `bottom-center`, or `bottom-right`.

Start with **64 kbit/s** on both editions. If players hear dropouts or choppy voice, try `Config.VoiceBitrate = 48000` and restart `sky_voice`. Voice Settings displays the value FiveM received. Set `Config.VoiceBitrate = false` to manage `voice_inBitrate` through `server.cfg`. [FiveM voice bitrate](https://docs.fivem.net/docs/client-manual/console-commands/#voice_inbitrate)

Set client convars in `server.cfg` before `ensure sky_voice`.

| Replicated convar | Use |
| --- | --- |
| `setr sky_voice_locale de` | Use the German menu. The default is `en`. [Translations](config/locales) |
| `setr voice_inBitrate 64000` | Set the server's voice bitrate when `Config.VoiceBitrate` is set to `false`. |
| `voice_defaultCycle` and `voice_defaultRadio` | Override the default key bindings from the Lua config. |
| `setr voice_enableUi 0` | Start with the speaking range HUD hidden. Players can change this in Voice Settings. |
| `voice_enableProximityCycle` and `voice_enableRadioAnim` | Set either to `0` to disable range cycling or the radio animation, respectively. Both default to `1`. |
| `voice_allowSetIntent` | Set to `0` to disable `voice_intent` on Legacy. Defaults to `1`. |
| `setr voice_useNativeAudio true` | Enable native audio on Legacy when using Mumble submixes. [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#submixes) |

## Megaphones and microphones

Configure speaking distances under `Config.Megaphone.Profiles`. The shipped profiles are `megaphone` at 35 m and `microphone` at 80 m. The speaker uses their usual voice input. An explicit server proximity override takes precedence. Turning off amplification restores the effective range for the player's current settings.

Server scripts can also pass a numeric distance in metres, including fractional values. `Config.Megaphone.MaxCustomDistance` caps numeric requests at 150.0 m by default. Named profiles keep their configured distances.

Fixed microphones are defined under `Config.Megaphone.Stations`. Set the `position` as a table with `x`, `y` and `z`, plus an interaction `radius` and a `profile`. Set `bucket` to restrict a station to an instance, or omit it to allow one speaker per routing bucket. The example `festival_stage` uses the Vespucci Beach Festival booth position. The server releases a station when its speaker leaves the radius or changes routing buckets. Spatial audio follows the speaker inside that radius.

Set `Config.Megaphone.Target` to `"ox_target"` for third-eye interaction or `"none"` for the custom **E** prompt. The E prompt also takes over if Ox is unavailable. Set `interact = true` on each station players can toggle. The included festival station uses E by default. Choose `"code"` for server exports only. The server checks the station's access mode, interaction radius, routing bucket and occupancy.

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

## Sky Voice API

Add `dependency 'sky_voice'` to the consuming resource's manifest and call `exports.sky_voice`. This exposes the full pma export set alongside the Sky Voice state, mute and proximity APIs. Server exports take the player's FiveM server ID. Use the [events](#events) to react to changes.

### Client exports

| Export | Returns |
| --- | --- |
| `getVoiceState()` | A copy of the local player's [voice state](#voice-state), or `nil` before the first state update. |
| `getRadioCommand()` | The configured push-to-talk command with its `+` prefix. The corresponding `-` command releases push-to-talk. |

```lua
local function showVoiceState(state)
    if state and not state.error then
        local proximity = LocalPlayer.state.proximity
        local distance = proximity and proximity.distance or state.distance
        print(("Radio %s, range %.1f m"):format(state.radio, distance))
    end
end

AddEventHandler("sky_voice:stateChanged", showVoiceState)
showVoiceState(exports.sky_voice:getVoiceState())
```

Most client setters return no value when accepted. A local validation failure can return `false, reason`. Channel requests are asynchronous. Read `radioChannel` or `callChannel` from the player state, or listen for the matching server notification.

#### Radio, calls and controls

| Export | Use |
| --- | --- |
| `setRadioChannel(channel)`, `SetRadioChannel(channel)`, `addPlayerToRadio(channel)` | Request a radio channel. Use `0` to leave. Access is checked on the server. |
| `removePlayerFromRadio()` | Leave the current radio channel. |
| `setCallChannel(callId)`, `SetCallChannel(callId)`, `addPlayerToCall(callId)` | Request a call. A new positive call ID requires `allow_client_calls`. The client can leave with `0`. A blocked request can return `false, "call_authorization_required"`. |
| `removePlayerFromCall()` | Leave the current call. |
| `setVoiceProperty(property, enabled)`, `SetMumbleProperty(property, enabled)`, `SetTokoProperty(property, enabled)` | Set `radioEnabled` or `micClicks`. `true` and `"true"` enable the option. |
| `toggleRadioAnim()` | Toggle the local radio animation flag. |
| `setDisableRadioAnim(disabled)` | Pass `true` to disable the local radio animation. |
| `getRadioAnimState()` | Returns `true` when radio animation is disabled. |
| `setRadioTalkAnim(dict, clip)` | Select the radio animation dictionary and clip. |
| `addRadioDisableBit(mask)`, `removeRadioDisableBit(mask)` | Set or clear bits in `disableRadio` using an integer mask from `1` to `65535`. Any nonzero mask blocks local radio push-to-talk. |
| `setAllowProximityCycleState(blocked)` | Pass `true` to block the range cycle command or `false` to allow it. |

#### Volume

Setters and getters use percentages from 0 to 100. Radio and call volume setters return `false, "unsupported_backend"` on Enhanced once the backend is known. The corresponding getters return the stored percentage and `"unsupported_backend"` as a second result. Mic clicks use local playback on both editions.

| Setter | Getter | Default |
| --- | --- | --- |
| `setRadioVolume(percent)` | `getRadioVolume()` | 60% |
| `setCallVolume(percent)` | `getCallVolume()` | 80% |
| `setMicClickOnVolume(percent)` | `getMicClickOnVolume()` | 60% |
| `setMicClickOffVolume(percent)` | `getMicClickOffVolume()` | 60% |

#### Legacy proximity, mute and submixes

The Mumble controls in this table return `false, "unsupported_backend"` on Enhanced. The two local mute getters continue to read the local Legacy mute list.

| Export | Use |
| --- | --- |
| `toggleMutePlayer(serverId)` | Toggle local playback mute for another player. |
| `isPlayerMuted(serverId)` | Returns `true` for a locally muted player or `nil` otherwise. |
| `getMutedPlayers()` | Returns a table keyed by locally muted server IDs with `true` values. |
| `registerCustomSubmix(callback)` | Register a named effect. The callback returns `{ name, submixId }`. Nearby players can select the effect through their `submix` state. |
| `setEffectSubmix(kind, submixId)` | Set the submix for `"radio"`, `"call"` or an existing custom effect. Use `-1` to clear the effect. |
| `overrideProximityRange(distance, disableCycle?)` | Apply a local range of 0 to 10,000 m. An optional truthy second argument blocks range cycling while the override is active. |
| `clearProximityOverride()` | Clear the local range override and its cycling lock. |
| `overrideProximityCheck(callback)` | Replace the target distance check. The callback receives a client player index and returns a truthy value to include that target. |
| `resetProximityCheck()` | Restore the default proximity target check. |
| `setListenerOverride(enabled)` | Listen to streamed players on their regular proximity channels. Pass `false` to clear the override. |
| `setVoiceState(mode, channel?)` | Use `"channel"` and a custom channel from `0` to `65535`, or `"proximity"` to return to regular proximity. |
| `addVoiceMode(distance, label)` | Add or replace a local range by its label. The distance is in metres and uses the configured preset bounds. |
| `removeVoiceMode(label)` | Remove a local range by its label. Returns `true` on success or `false` on failure. At least one range must remain. |

### Server exports

| Export | Use |
| --- | --- |
| `getPlayerVoiceState(serverId)` | Read the player's [voice state](#voice-state). Returns `nil` if the server has no active voice state for that player. |
| `setPlayerRadio(serverId, channel)` | Assign a radio channel or pass `0` to leave. A server assignment can bypass the public limit and ACE lookup. Registered channel checks still apply. |
| `setPlayerCall(serverId, callId)` | Assign a call or pass `0` to leave a call owned by the caller. Use the same positive ID for all participants and assign them from the same resource. |
| `setPlayerMuted(serverId, muted, seconds?, moderator?, reason?)` | Set the server mute. `seconds` defaults to `0` for an indefinite mute and supports timed mutes up to 86,400 seconds. Pass an optional reason of up to 160 characters for the mute notice. `moderator` is forwarded to the mute event. |
| `setPlayerProximityOverride(serverId, range?)` | Set a speaking distance in metres between 0.5 and `max_proximity_distance`. Pass `nil` to restore the active amplifier or selected preset. |
| `setPlayerMegaphone(serverId, profileOrDistance?)` | Apply a named portable profile or a numeric distance between 0.5 m and `Config.Megaphone.MaxCustomDistance`. Older calls can still pass `nil` or `false` to release amplification. |
| `setPlayerMegaphoneState(serverId, enabled, profileOrDistance?)` | Pass `false` to release this resource's portable profile or station. For `true`, pass a profile name or a numeric distance. |
| `setPlayerMegaphoneStation(serverId, stationId)` | Use a fixed microphone while the player is within its configured radius and routing bucket. |
| `getMegaphoneStations()` | Get a table of configured stations by ID with `position`, `radius`, `bucket`, `profile` and `interact`. |
| `getPlayersInRadioChannel(channel)`, `GetPlayersInRadioChannel(channel)` | Returns a map of server ID to transmitting boolean. Idle members have a `false` value. An empty or unknown channel yields an empty table. |
| `addChannelCheck(channel, callback)` | Register the access check for a radio channel. The callback receives the joining server ID. A truthy result grants access, including for server assignments. |
| `removeChannelCheck(channel)` | Remove the calling resource's channel check and reapply the channel's access rules. |
| `overrideRadioNameGetter(resourceName, callback)` | Set the callback for radio display names on future joins. It receives a server ID and returns a string. The first argument is retained for compatibility. Ownership comes from the invoking resource. |
| `isValidPlayer(serverId)` | Returns `{ radio, call, lastRadio, lastCall }` for a connected player with voice state, initializing it when needed. Returns `nil` if voice state is unavailable. |

Channel assignments, server mute and server proximity setters return `true` on success or `false, reason` on failure. Common failures include `invalid_setting` for bad input, `radio_denied` for a failed channel check, `call_busy` when a different resource or the client owns the current call, and `capacity` when Enhanced cannot allocate a channel. Radio also returns `slow_down` if the assignment or its channel check changes during the request.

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

#### Radio access checks

Only one check is active per radio channel. The resource that registered it can remove it, and stopping that resource removes its checks. The most recent name getter supplies names up to 128 bytes on future joins. The FiveM player name is used when the callback is unavailable, fails or returns a value other than a string.

```lua
exports.sky_voice:addChannelCheck(101, function(serverId)
    return IsPlayerAceAllowed(serverId, "sky_voice.radio.101")
end)
```

`addChannelCheck` and `overrideRadioNameGetter` return `false, "invalid_setting"` for invalid input and no value on success. `removeChannelCheck` returns no value.

### Voice state

| Field | Value |
| --- | --- |
| `backend` | `"legacy"` or `"enhanced"`. |
| `mode` and `mode_name` | One-based server preset index and stable preset name. |
| `distance` | Speaking distance in metres from the server preset or override. |
| `proximity_overridden` | Boolean indicating a server-side distance override. |
| `radio` and `call` | Channel IDs. `0` means the player has no channel of that type. |
| `transmitting` | Boolean indicating server-confirmed radio push-to-talk. |
| `muted` | Server mute flag. |
| `mute_duration` | Applied mute duration in seconds, or `0` for an indefinite mute. Present while muted. |
| `mute_reason` | Reason for the active server mute, if supplied. |
| `megaphone` | Active megaphone or microphone profile, or `"custom"` for a numeric range. Omitted while inactive. |
| `megaphone_station` | ID of the active fixed microphone, if any. |
| `interactive_station` | ID of the active microphone controlled by the resource's built-in world interaction. |
| `bucket` | Current OneSync routing bucket. |
| `error` | An [initialization error](#initialization-errors) when the client cannot initialize voice. |

On Legacy, local pma distance overrides and mode lists take precedence in the client. Read `LocalPlayer.state.proximity` for the effective local range.

### Initialization errors

| Code | Meaning |
| --- | --- |
| `voice_conflict` | The original pma-voice resource is running. |
| `voice_disabled` | Server voice chat is disabled on Enhanced. |
| `mumble_enabled` | Enhanced is using Mumble compatibility. |
| `artifact_unsupported` | The server artifact lacks the required Enhanced voice natives. |
| `capacity` | Enhanced could not allocate a proximity channel for the player. |

## pma-voice compatibility

The manifest provides `pma-voice`. Existing integrations can keep `dependency 'pma-voice'` and use the same pma export names under `exports["pma-voice"]`. Start `sky_voice` before consumers and restart any consumers that cached export references after a hot restart. FiveM lifecycle events use the resource name `sky_voice`. [Upstream pma-voice reference](https://github.com/AvarianKnight/pma-voice/blob/6c9d96ed7a02e30912f1a0ce92629bf9afbbca8c/README.md#exports)

The `pma-voice` namespace exposes the 39 pma client exports and 8 pma server exports from the API tables. Its server-side `setPlayerRadio` and `setPlayerCall` return no value on success and `false, reason` on failure. Under `exports.sky_voice`, those setters return a boolean success result.

## SaltyChat events

For integrations that consume SaltyChat events, declare `dependency 'sky_voice'` and listen with `AddEventHandler` on the client. Sky Voice publishes these events on Legacy and Enhanced and pauses them while a resource named `saltychat` is running. [SaltyChat event reference](https://github.com/SaltyHub-net/saltychat-fivem/blob/2e816b0ce56479ee55e29069747160d27fa2e405/README.md#events)

| Event | Arguments | FiveM source |
| --- | --- | --- |
| `SaltyChat_PluginStateChanged` | `state` | `0` while waiting or stopped, `2` when the FiveM voice backend is ready. |
| `SaltyChat_TalkStateChanged` | `talking` | Local voice activity reported by FiveM. |
| `SaltyChat_VoiceRangeChanged` | `distance, index, rangeCount` | Effective distance in metres, zero-based range index and preset count. A distance outside the preset list has index `-1`. |
| `SaltyChat_MicStateChanged` | `muted` | Effective in-game mute from the Sky Voice server mute and the available FiveM voice and mic toggles. |
| `SaltyChat_MicEnabledChanged` | `enabled` | FiveM microphone setting when exposed by the client. |
| `SaltyChat_SoundStateChanged` | `muted` | FiveM voice output when voice chat is off or its volume is zero. |
| `SaltyChat_SoundEnabledChanged` | `enabled` | FiveM voice chat setting when exposed by the client. |
| `SaltyChat_RadioChannelChanged` | `channel, primary` | The channel as a string, or `nil` on leave. `primary` is `true`. |
| `SaltyChat_RadioTrafficStateChanged` | `primaryReceive, primaryTransmit, secondaryReceive, secondaryTransmit` | The primary flags follow the radio roster and server-confirmed push-to-talk. Both secondary flags are `false`. |

Sky Voice uses a single primary radio channel. Microphone and sound events describe settings exposed by the FiveM client and can be used to update an in-game HUD.

## Events

### Sky Voice client events

Listen with `AddEventHandler` on the client.

| Event | Arguments | When |
| --- | --- | --- |
| `sky_voice:stateChanged` | `state` | A new player voice state arrives or the player chooses a local Legacy preset. |
| `sky_voice:profileChanged` | — | A server voice profile arrives on the client. |
| `sky_voice:localModesChanged` | — | A Legacy local preset or range override changes. |
| `sky_voice:adminChanged` | `readId?` | Administration receives updated data or permissions. |

### pma-voice client-local events

Call `pma-voice:settingsCallback` with `TriggerEvent` to read the local preset list. Listen for the local notifications with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:settingsCallback` | `callback` | Calls `callback({ voiceModes = modes })`. Each list item is `{ distance, label }`. |
| `pma-voice:radioActive` | `active` | The local radio push-to-talk state changes. |
| `pma-voice:setTalkingMode` | `index` | The local proximity preset index changes after initialization. |
| `pma-voice:toggleRadioAnim` | `disabled` | The local radio animation disabled flag is set or toggled. |
| `pma-voice:registerCustomSubmixes` | — | The first successful client voice sync completes. |

### pma-voice server-local events

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:playerMuted` | `serverId, moderator, muted, seconds` | The server sets or clears a player mute, including expiry of a timed mute. |

### pma-voice notifications to clients

Register these events on the client with `RegisterNetEvent`.

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:clSetPlayerRadio` | `channel` | The player's radio channel is published. `0` clears it. |
| `pma-voice:clSetPlayerCall` | `callId` | The player's call channel is published. `0` clears it. |
| `pma-voice:radioChangeRejected` | — | A client's radio channel request is rejected. |
| `pma-voice:syncRadioData` | `members, ownRadioName` | The radio roster is published. `members` maps server IDs to transmitting booleans. `ownRadioName` is a string or `false`. |
| `pma-voice:syncCallData` | `members` | The call roster is published. `members` maps server IDs to `true`. |
| `pma-voice:addPlayerToRadio` | `serverId, name` | A player joins the recipient's radio channel. |
| `pma-voice:removePlayerFromRadio` | `serverId` | A player leaves the radio channel. The departing player receives their own removal too. |
| `pma-voice:addPlayerToCall` | `serverId` | A player joins the recipient's call. |
| `pma-voice:removePlayerFromCall` | `serverId` | A player leaves the call. The departing player receives their own removal too. |
| `pma-voice:setTalkingOnRadio` | `serverId, active` | A radio member starts or stops transmitting. |

### pma-voice requests from clients

The server applies each request to the sending player. Use the client exports for new pma-compatible integrations.

| Event | Arguments | Request |
| --- | --- | --- |
| `pma-voice:setPlayerRadio` | `channel` | Join a radio channel or leave with `0`. Radio access rules apply. |
| `pma-voice:setPlayerCall` | `callId` | Join a client call when enabled or leave the current call with `0`. |
| `pma-voice:setTalkingOnRadio` | `active` | Start or stop radio transmission for the sender's current radio channel. |

<details>
<summary>Sky Voice transport and NUI</summary>

Voice synchronization, push-to-talk and the settings menu use these messages. Integrations use the [exports](#sky-voice-api) and local events above.

| Direction | Network event | Arguments |
| --- | --- | --- |
| Client → server | `sky_voice:ready` | `preferredMode?` |
| Client → server | `sky_voice:settings` | `requestId, kind, value`. `kind` is `"mode"`, `"radio"` or `"call"`. |
| Client → server | `sky_voice:ptt` | `active` |
| Client → server | `sky_voice:admin:read` | `readId?` |
| Client → server | `sky_voice:admin:save` | `requestId, profile`. The profile carries `revision`, `modes`, `default_mode` and an optional `public_radio_limit` override. Omitting the override preserves the existing radio policy. |
| Server → client | `sky_voice:state` | `state, requestId?, failure?` |
| Server → client | `sky_voice:profile` | `profile` |
| Server → client | `sky_voice:admin:state` | `profileOrFalse, requestId?, failure?, readId?` |
| Server → client | `sky_voice:roster` | `kind, room, members`. Legacy roster snapshot. |
| Server → client | `sky_voice:member` | `kind, room, serverId, active?`. Legacy roster update. `nil` removes the member. |

| Direction | NUI callback or action | Use |
| --- | --- | --- |
| Browser → client | `ready`, `close` | Request the current menu state or close the menu. |
| Browser → client | `change` | Send `{ kind, value }` for `mode` or `admin`. |
| Browser → client | `volume` | Send `{ kind = "call", value }` with a volume percentage on Legacy. |
| Client → browser | `sky_voice:settings` | Update the menu state, available settings and labels. |
| Client → browser | `sky_voice:muteHud` | Show or hide the server mute notice. Visible messages include its `position`, `duration` in seconds, optional `reason` and localized `labels`. |
| Client → browser | `sky_voice:radioClick` | Play a local mic click with `active` and a volume from 0 to 1. |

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
