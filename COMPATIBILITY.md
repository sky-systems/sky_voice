<p align="center">
  <img src="assets/readme/compatibility.svg" alt="Compatibility. pma-voice and SaltyChat.">
</p>

# pma-voice and SaltyChat compatibility

[Sky Voice README](README.md) · [pma-voice exports](#pma-voice-exports) · [pma-voice events](#pma-voice-events) · [SaltyChat events](#saltychat-events)

## pma-voice exports

The manifest provides `pma-voice`. Existing integrations can keep `dependency 'pma-voice'` and call `exports["pma-voice"]`. Start `sky_voice` before its consumers. After a hot restart, restart consumers that cached export references. FiveM lifecycle events use the resource name `sky_voice`. [Upstream pma-voice reference](https://github.com/AvarianKnight/pma-voice/blob/6c9d96ed7a02e30912f1a0ce92629bf9afbbca8c/README.md#exports)

Sky Voice exposes 39 pma-voice client exports and 8 server exports. The export names are also available under `exports.sky_voice`. On `exports["pma-voice"]`, the server setters `setPlayerRadio` and `setPlayerCall` return no value on success and `false, reason` on failure. On `exports.sky_voice`, they return `true` on success and `false, reason` on failure.

### Phone calls with no audio

If the phone shows a call timer but the voice HUD has no active call, check F8 on both clients. A message with `call_authorization_required` means a phone requested a new call from the client while Sky Voice expects the server to assign it.

- **Server-managed phones** can keep the default settings. Assign both participants with `exports.sky_voice:setPlayerCall(playerId, callId)` from the same server resource. Use `0` for each participant when the call ends.
- **Client-managed phones** such as builds of RoadPhone that call `addPlayerToCall` in their client bridge can use `Config.allow_client_calls = true` in `sky_voice/config/config.lua`. This lets any client request an ID in the shared client call pool. Enable it only if you accept that trade-off. Keep `pma-voice` as the export name in the phone.

Restart `sky_voice` first, then the phone. Start a fresh call outside speaking range. Both players should see an active call, hear each other and lose the connection when either hangs up.

### Client exports

Most client setters return no value when accepted. A local validation failure can return `false, reason`. Channel requests are asynchronous. Read `radioChannel` or `callChannel` from the player state, or listen for the matching server notification. For client requests above the public radio limit, use a registered channel check or enable `Config.allow_radio_ace` and grant a frequency ACE.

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
| `setPlayerRadio(serverId, channel)` | Assign a radio channel or pass `0` to leave. A server assignment can bypass the public limit and ACE lookup. Registered channel checks still apply. |
| `setPlayerCall(serverId, callId)` | Assign a call or pass `0` to leave a call owned by the caller. Use the same positive ID for all participants and assign them from the same resource. |
| `getPlayersInRadioChannel(channel, includeListeners?)`, `GetPlayersInRadioChannel(channel, includeListeners?)` | Returns a map of primary members by server ID with their transmitting status. Pass `true` to include receive-only listeners with a `false` value. An empty or unknown channel yields an empty table. |
| `addChannelCheck(channel, callback)` | Register the access check for a radio channel. The callback receives the joining server ID. A truthy result grants access, including for server assignments. |
| `removeChannelCheck(channel)` | Remove the calling resource's channel check and reapply the channel's access rules. |
| `overrideRadioNameGetter(resourceName, callback)` | Set the callback for radio display names on future joins. It receives a server ID and returns a string. The first argument is retained for compatibility. Ownership comes from the invoking resource. |
| `isValidPlayer(serverId)` | Returns `{ radio, call, lastRadio, lastCall }` for a connected player with voice state, initializing it when needed. Returns `nil` if voice state is unavailable. |

Only one check is active per radio channel. The resource that registered it can remove it. Stopping that resource also removes its checks.

The most recent name getter supplies names up to 128 bytes on future joins. The FiveM player name is used when the callback is unavailable, fails or returns a value other than a string.

`addChannelCheck` and `overrideRadioNameGetter` return `false, "invalid_setting"` for invalid input and no value on success. `removeChannelCheck` returns no value.

For native integrations, see [Sky Voice API](README.md#sky-voice-api).

## pma-voice events

### Client-local events

Call `pma-voice:settingsCallback` with `TriggerEvent` to read the local preset list. Listen for the local notifications with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:settingsCallback` | `callback` | Calls `callback({ voiceModes = modes })`. Each list item is `{ distance, label }`. |
| `pma-voice:radioActive` | `active` | The local radio push-to-talk state changes. |
| `pma-voice:setTalkingMode` | `index` | The initial proximity preset becomes available or the selected index changes. |
| `pma-voice:toggleRadioAnim` | `disabled` | The local radio animation disabled flag is set or toggled. |
| `pma-voice:registerCustomSubmixes` | — | The first successful client voice sync completes. |

### Server-local events

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:playerMuted` | `serverId, moderator, muted, seconds` | The server sets or clears a player mute, including expiry of a timed mute. |

### Server notifications

Register these events on the client with `RegisterNetEvent`.

| Event | Arguments | When |
| --- | --- | --- |
| `pma-voice:clSetPlayerRadio` | `channel` | The player's radio channel is published. `0` clears it. |
| `pma-voice:clSetPlayerCall` | `callId` | The player's call channel is published. `0` clears it. |
| `pma-voice:radioChangeRejected` | — | A client's radio channel request is rejected. |
| `pma-voice:syncRadioData` | `members, ownRadioName` | The radio roster is published. `members` maps server IDs to transmitting booleans. `ownRadioName` is a string or `false`. |
| `pma-voice:syncCallData` | `members` | The call roster maps each participant's server ID to `true` when their call microphone is enabled or `false` when muted. Both values indicate membership. |
| `pma-voice:addPlayerToRadio` | `serverId, name` | A player joins the recipient's radio channel. |
| `pma-voice:removePlayerFromRadio` | `serverId` | A player leaves the radio channel. The departing player receives their own removal too. |
| `pma-voice:addPlayerToCall` | `serverId` | A player joins the recipient's call. |
| `pma-voice:removePlayerFromCall` | `serverId` | A player leaves the call. The departing player receives their own removal too. |
| `pma-voice:setTalkingOnRadio` | `serverId, active` | A radio member starts or stops transmitting. |

### Client requests

The server applies each request to the sending player. Use the client exports for new pma-compatible integrations.

| Event | Arguments | Request |
| --- | --- | --- |
| `pma-voice:setPlayerRadio` | `channel` | Join a radio channel or leave with `0`. Radio access rules apply. |
| `pma-voice:setPlayerCall` | `callId` | Join a client call when enabled or leave the current call with `0`. |
| `pma-voice:setTalkingOnRadio` | `active` | Start or stop radio transmission for the sender's current radio channel. |

## SaltyChat events

Declare `dependency 'sky_voice'` and register client-local handlers. Sky Voice uses the selected backend's audio state and pauses its events while the original `saltychat` resource is running. [SaltyChat event reference](https://github.com/SaltyHub-net/saltychat-fivem/blob/2e816b0ce56479ee55e29069747160d27fa2e405/README.md#events)

### Connection, speech and range

```lua
AddEventHandler("SaltyChat_PluginStateChanged", function(state)
    SetVoiceReady(state == 2)
end)

AddEventHandler("SaltyChat_TalkStateChanged", function(talking)
    SetSpeaking(talking)
end)

AddEventHandler("SaltyChat_VoiceRangeChanged", function(distance, index, rangeCount)
    SetRange(distance, index, rangeCount)
end)
```

`0` means waiting or disconnected and `2` means ready. The range index is zero-based. Custom ranges outside the presets report `-1`.

### Microphone and sound

```lua
AddEventHandler("SaltyChat_MicStateChanged", function(muted) SetMicrophoneMuted(muted) end)
AddEventHandler("SaltyChat_MicEnabledChanged", function(enabled) SetMicrophoneEnabled(enabled) end)
AddEventHandler("SaltyChat_SoundStateChanged", function(muted) SetVoiceMuted(muted) end)
AddEventHandler("SaltyChat_SoundEnabledChanged", function(enabled) SetVoiceEnabled(enabled) end)
```

### Radio

```lua
AddEventHandler("SaltyChat_RadioChannelChanged", function(channel, primary)
    SetRadioChannel(channel, primary)
end)

AddEventHandler("SaltyChat_RadioTrafficStateChanged", function(primaryReceive, primaryTransmit, secondaryReceive, secondaryTransmit)
    SetRadioTraffic(primaryReceive, primaryTransmit, secondaryReceive, secondaryTransmit)
end)
```

Channels are reported as strings or `nil` after leaving. Secondary transmission is supported in [TeamSpeak mode](teamspeak_plugin/README.md).

### SaltyChat-style client reads

```lua
local ready = exports.sky_voice:GetPluginState() == 2
local distance = exports.sky_voice:GetVoiceRange()
local primary = exports.sky_voice:GetRadioChannel(true)
local secondary = exports.sky_voice:GetRadioChannel(false)
local volume = exports.sky_voice:GetRadioVolume()
local micClicks = exports.sky_voice:GetMicClick()
```

`GetRadioVolume()` returns a value from `0.0` to `1.0`. For channel assignment, calls and microphone stations, use the [Sky Voice API](README.md#sky-voice-api). For direct connection/status events, see the [TeamSpeak-only API](teamspeak_plugin/README.md#teamspeak-only-api).
