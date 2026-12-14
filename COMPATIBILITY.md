<p align="center">
  <img src="assets/readme/compatibility.svg" alt="Compatibility. pma-voice and SaltyChat.">
</p>

# Voice resource compatibility

[Sky Voice README](README.md) · [Provider comparison](#compare-voice-providers) · [pma-voice](#pma-voice-exports) · [SaltyChat](#saltychat-exports) · [YaCA Voice](#yaca-voice)

## Compare voice providers

Use these examples to map common FiveM integrations to each provider's public API. The radio events report activity or frequency changes, depending on the provider. Check the linked references for arguments, execution side and return values. A dash means the linked API has no documented equivalent for that row.

| Integration                | Sky Voice                    | pma-voice                  | SaltyChat                            | YaCA Voice                        |
| -------------------------- | ---------------------------- | -------------------------- | ------------------------------------ | --------------------------------- |
| Voice transport            | Cfx channels, Mumble or TS3  | Mumble                     | TeamSpeak 3                          | TeamSpeak 3                       |
| Backend feature flags      | `getCapabilities`            | —                          | —                                    | —                                 |
| Override speaking range    | `setPlayerProximityOverride` | `overrideProximityRange`   | `SetPlayerVoiceRange`                | `setPlayerVoiceRange`             |
| Primary radio              | `setPlayerRadio`             | `setPlayerRadio`           | `SetPlayerRadioChannel`              | `setPlayerRadioChannel`           |
| Second radio               | `setPlayerSecondaryRadio`    | —                          | `SetPlayerRadioChannel`              | `setPlayerRadioChannel`           |
| Radio roster               | `getPlayersInRadioChannel`   | `getPlayersInRadioChannel` | `GetPlayersInRadioChannel`           | `getPlayersInRadioFrequency`      |
| Radio access rules         | `addChannelCheck`            | `addChannelCheck`          | —                                    | `setSecuredRadioFrequency`        |
| Call membership            | `setPlayerCall`              | `setPlayerCall`            | `AddPlayerToCall`                    | `callPlayer`                      |
| Call-only mic mute         | `setPlayerCallMuted`         | —                          | —                                    | `muteOnPhone`                     |
| Phone speaker              | `setPlayerCallSpeaker`       | —                          | `SetPhoneSpeaker`                    | `enablePhoneSpeaker`              |
| Radio speaker              | `setPlayerRadioSpeaker`      | —                          | `SetPlayerRadioSpeaker`              | —                                 |
| 2D/3D call channel         | `setCallChannelMode`         | —                          | —                                    | —                                 |
| 2D/3D radio channel        | `setRadioChannelMode`        | —                          | —                                    | —                                 |
| Radio volume               | `setPlaybackVolume`          | `setRadioVolume`           | `SetRadioVolume`                     | `changeRadioChannelVolumeRaw`     |
| Scripted radio output      | `setPlaybackOutput`          | —                          | —                                    | `changeRadioChannelStereoRaw`     |
| Radio towers               | `setRadioTowerEnabled`       | —                          | `SetRadioTowers`                     | `setRadioTowers`                  |
| Portable megaphone         | `setPlayerMegaphoneState`    | —                          | Separate add-on                      | `useMegaphone`                    |
| Stage microphone and PA    | `setPlayerMegaphoneStation`  | —                          | —                                    | `setPlayerMicrophone`             |
| Client radio event example | `sky_voice:radioActivity`    | `pma-voice:radioActive`    | `SaltyChat_RadioTrafficStateChanged` | `yaca:external:setRadioFrequency` |

- **Sky Voice.** Read `getCapabilities()` on the client or server to discover what the active backend can do. Channel modes are available on Enhanced and TeamSpeak. Device speakers, tower routing and PA speaker groups use TeamSpeak. Microphone stations can extend voice range on any backend when configured. [Sky Voice API](api/shared.md) · [Voice mode comparison](api/shared.md#compare-voice-modes)
- **pma-voice.** Uses Mumble. FiveM Enhanced provides the `sv_mumble` compatibility setting for the deprecated Mumble path. [pma-voice API](https://github.com/AvarianKnight/pma-voice#exports) · [Cfx voice documentation](https://docs.fivem.net/docs/scripting-manual/voice/#fivem-for-gtav-enhanced)
- **SaltyChat.** Its documented radio setter uses a boolean to select primary or secondary, and calls take a string identifier. Its tower setter replaces the tower list. The public example also has a megaphone keybind for police vehicles. SaltyHub sells a separate handheld megaphone integration. [SaltyChat API](https://github.com/SaltyHub-net/saltychat-fivem#exports) · [Vehicle keybinds](https://github.com/SaltyHub-net/saltychat-fivem#keybinds) · [Megaphone add-on](https://saltyhub.net/products/6949995)
- **YaCA Voice.** Its radio setter takes a slot index and string frequency. Its public API also includes spectator voice through `setPlayerGhosting`. [YaCA Voice API](https://github.com/yaca-systems/fivem-yaca-typescript#exports)

A compatible resource alias keeps the documented FiveM calls available under the original resource name. Check this page for the supported exports and events and use a build with the alias you need. The table covers the current source. The published `1.0.0` package includes the `pma-voice` alias. TeamSpeak mode and the SaltyChat and YaCA aliases require a newer build.

### Costs and add-ons

Vendor plans checked on 11 December 2026.

- **Sky Voice** is free under GPL-3.0. The optional TeamSpeak mode needs a TeamSpeak 3 server. Any hosting or TeamSpeak licensing costs are separate. [Sky Voice license](LICENSE) · [TeamSpeak hosting](https://www.teamspeak.com/en/features/licensing/)
- **pma-voice** is free under the MIT license. [pma-voice license](https://github.com/AvarianKnight/pma-voice/blob/main/LICENSE)
- **SaltyChat** lists a free Starter plan for testing with up to 32 players, paid Community and Professional plans for up to 128 and unlimited players respectively, and free licenses by request for eligible non-profit servers. SaltyHub also sells a Radio Overlay and a Megaphone resource separately. [SaltyChat plans](https://saltychat.gg/products/saltychat-license) · [Radio Overlay](https://saltyhub.net/products/6949991) · [Megaphone](https://saltyhub.net/products/6949995)
- **YaCA Voice** requires a license. Its terms distinguish non-commercial use from commercial use. The paid commercial license is offered monthly or with unlimited duration. [YaCA terms](https://yaca.systems/tos) · [YaCA licensing](https://yaca.systems/licenses)

## Switch an existing integration

1. Remove the startup entry for the original voice resource and move its folder outside active resources.
2. Install a Sky Voice build that declares the resource name your integration needs. The original `1.0.0` release declares `pma-voice`. The current source also declares `saltychat` and `yaca-voice`.
3. Put `ensure sky_voice` before phone, radio and framework consumers. Restart FXServer and reconnect your clients when switching providers or adding a new alias.
4. Keep supported calls such as `exports["pma-voice"]:setPlayerRadio(...)` under their existing resource name. For new code, use the [shared API](api/shared.md).

FiveM uses `provide` for resource lookup and dependency resolution. Sky Voice registers each compatibility export under the name and execution side that the consumer expects. Use the actual resource name `sky_voice` for lifecycle events and for detecting Sky Voice in a provider adapter. Older provider-selection code that depends on the alias's resource state needs a separate `sky_voice` check. Following a hot restart, restart resources that use cached alias exports. If the client still holds an old reference, reconnect it. [Cfx manifest](https://docs.fivem.net/docs/scripting-reference/resource-manifest/#provide)

Compatibility is for FiveM scripts. When selecting TeamSpeak, players install the matching [Sky Voice TeamSpeak plugin](teamspeak_plugin/README.md).

## Device speaker support

The original SaltyChat resource documents phone and radio speaker controls. YaCA Voice documents a phone speaker. Using their export names with Sky Voice selects Sky Voice's implementation. Its handset and radio speakers for nearby players require the TeamSpeak backend.

- SaltyChat `SetPhoneSpeaker`, `SetPlayerRadioSpeaker`, `SetRadioSpeaker` — TeamSpeak
- YaCA Voice `enablePhoneSpeaker` — TeamSpeak

The common call, radio and megaphone APIs also work with native voice. [SaltyChat exports](https://github.com/SaltyHub-net/saltychat-fivem#exports) · [YaCA Voice exports](https://github.com/yaca-systems/fivem-yaca-typescript#exports)

## HUD and phone setup

The [integration folder](integrations/README.md) contains install guides and files for JG HUD, vms_hud, Tuff HUD, LB Phone, SD Phone and D-Phone Paid. Start `sky_voice` before the HUD or phone.

## pma-voice exports

Existing integrations can keep `dependency 'pma-voice'` and call `exports["pma-voice"]`. [Upstream pma-voice reference](https://github.com/AvarianKnight/pma-voice/blob/6c9d96ed7a02e30912f1a0ce92629bf9afbbca8c/README.md#exports)

Sky Voice exposes 39 pma-voice client exports and 8 server exports. The export names are also available under `exports.sky_voice`. On `exports["pma-voice"]`, the server setters `setPlayerRadio` and `setPlayerCall` return no value on success and `false, reason` on failure. On `exports.sky_voice`, they return `true` on success and `false, reason` on failure.

### Client exports

Most client setters return no value when accepted. A local validation failure can return `false, reason`. Channel requests are asynchronous. Read `radioChannel` or `callChannel` from the player state, or listen for the matching server notification. To restrict a radio frequency, register a server-side check with `addChannelCheck`.

#### Radio, calls and controls

- `setRadioChannel(channel)`, `SetRadioChannel(channel)`, `addPlayerToRadio(channel)` — Request a radio channel. Use `0` to leave. Access is checked on the server.
- `removePlayerFromRadio()` — Leave the current radio channel.
- `setCallChannel(callId)`, `SetCallChannel(callId)`, `addPlayerToCall(callId)` — Request a call. A new positive call ID needs server authorization. The LB Phone bridge checks the active vendor call, and legacy client-only integrations can opt in through `allow_client_calls`. The client can leave with `0`. A blocked request can return `false, "call_authorization_required"`.
- `removePlayerFromCall()` — Leave the current call.
- `setVoiceProperty(property, enabled)`, `SetMumbleProperty(property, enabled)`, `SetTokoProperty(property, enabled)` — Set `radioEnabled` or `micClicks`. `true` and `"true"` enable the option.
- `toggleRadioAnim()` — Toggle the local radio animation flag.
- `setDisableRadioAnim(disabled)` — Pass `true` to disable the local radio animation.
- `getRadioAnimState()` — Returns `true` when radio animation is disabled.
- `setRadioTalkAnim(dict, clip)` — Select the radio animation dictionary and clip.
- `addRadioDisableBit(mask)`, `removeRadioDisableBit(mask)` — Set or clear bits in `disableRadio` using an integer mask from `1` to `65535`. Any nonzero mask blocks local radio push-to-talk.
- `setAllowProximityCycleState(blocked)` — Pass `true` to block the range cycle command or `false` to allow it.

#### Volume

Setters and getters use percentages from 0 to 100. Radio and call volume setters work on Legacy and TeamSpeak. They return `false, "unsupported_backend"` on Enhanced once the backend is known. The corresponding getters return the stored percentage and `"unsupported_backend"` as a second result. Mic clicks use local playback on both editions.

- `setRadioVolume(percent)`
  - `getRadioVolume()`
  - 60%
- `setCallVolume(percent)`
  - `getCallVolume()`
  - 80%
- `setMicClickOnVolume(percent)`
  - `getMicClickOnVolume()`
  - 60%
- `setMicClickOffVolume(percent)`
  - `getMicClickOffVolume()`
  - 60%

#### Legacy proximity, mute and submixes

The Mumble setters return `false, "unsupported_backend"` on Enhanced and TeamSpeak. The local mute getters report Legacy mutes, or `nil` and an empty table outside Legacy, respectively.

- `toggleMutePlayer(serverId)` — Toggle local playback mute for another player.
- `isPlayerMuted(serverId)` — Returns `true` for a locally muted player or `nil` otherwise.
- `getMutedPlayers()` — Returns a table keyed by locally muted server IDs with `true` values.
- `registerCustomSubmix(callback)` — Register a named effect. The callback returns `{ name, submixId }`. Nearby players can select the effect through their `submix` state.
- `setEffectSubmix(kind, submixId)` — Set the submix for `"radio"`, `"call"` or an existing custom effect. Use `-1` to clear the effect.
- `overrideProximityRange(distance, disableCycle?)` — Apply a local range of 0 to 10,000 m. An optional truthy second argument blocks range cycling while the override is active.
- `clearProximityOverride()` — Clear the local range override and its cycling lock.
- `overrideProximityCheck(callback)` — Replace the target distance check. The callback receives a client player index and returns a truthy value to include that target.
- `resetProximityCheck()` — Restore the default proximity target check.
- `setListenerOverride(enabled)` — Listen to streamed players on their regular proximity channels. Pass `false` to clear the override.
- `setVoiceState(mode, channel?)` — Use `"channel"` and a custom channel from `0` to `65535`, or `"proximity"` to return to regular proximity.
- `addVoiceMode(distance, label)` — Add or replace a local range by its label. The distance is in metres and uses the configured preset bounds.
- `removeVoiceMode(label)` — Remove a local range by its label. Returns `true` on success or `false` on failure. At least one range must remain.

### Server exports

- `setPlayerRadio(serverId, channel)` — Assign a radio channel or pass `0` to leave. Registered channel checks and secured frequency rules apply.
- `setPlayerCall(serverId, callId)` — Assign a call or pass `0` to leave a call owned by the caller. Use the same positive ID for all participants and assign them from the same resource.
- `getPlayersInRadioChannel(channel, includeListeners?)`, `GetPlayersInRadioChannel(channel, includeListeners?)` — Returns primary members by server ID with their transmitting status. Pass `true` to include secondary members with the same status values. An empty or unknown channel yields an empty table.
- `addChannelCheck(channel, callback)` — Register the access check for a radio channel. The callback receives the joining server ID. A truthy result grants access, including for server assignments.
- `removeChannelCheck(channel)` — Remove the calling resource's channel check. Other configured access rules still apply.
- `overrideRadioNameGetter(resourceName, callback)` — Set the callback for radio display names on future joins. It receives a server ID and returns a string. The first argument is retained for compatibility. Ownership comes from the invoking resource.
- `isValidPlayer(serverId)` — Returns `{ radio, call, lastRadio, lastCall }` for a connected player with voice state, initializing it when needed. Returns `nil` if voice state is unavailable.

Only one check is active per radio channel. The resource that registered it can remove it. Stopping that resource also removes its checks.

The most recent name getter supplies names up to 128 bytes on future joins. The FiveM player name is used when the callback is unavailable, fails or returns a value other than a string.

`addChannelCheck` and `overrideRadioNameGetter` return `false, "invalid_setting"` for invalid input and no value on success. `removeChannelCheck` returns no value.

For native integrations, see [Sky Voice API](README.md#sky-voice-api).

## pma-voice events

### Client-local events

```lua
TriggerEvent("pma-voice:settingsCallback", function(settings)
    for _, mode in ipairs(settings.voiceModes) do print(mode[1], mode[2]) end
end)

AddEventHandler("pma-voice:radioActive", function(active)
    print("Radio PTT", active)
end)
```

Call `pma-voice:settingsCallback` with `TriggerEvent` to read the local preset list. Listen for the local notifications with `AddEventHandler`.

- `pma-voice:settingsCallback`
  - `callback`
  - Calls `callback({ voiceModes = modes })`. Each list item is `{ distance, label }`.
- `pma-voice:radioActive`
  - `active`
  - The local radio push-to-talk state changes.
- `pma-voice:setTalkingMode`
  - `index`
  - The local proximity preset index changes after initialization.
- `pma-voice:toggleRadioAnim`
  - `disabled`
  - The local radio animation disabled flag is set or toggled.
- `pma-voice:registerCustomSubmixes` — The first successful client voice sync completes.

### Server-local events

- `pma-voice:playerMuted`
  - `serverId, moderator, muted, seconds`
  - The server sets or clears a player mute, including expiry of a timed mute.

### Server notifications

Register these events on the client with `RegisterNetEvent`.

```lua
RegisterNetEvent("pma-voice:clSetPlayerCall", function(callId)
    if source ~= 65535 then return end
    print("Current call", callId)
end)
```

- `pma-voice:clSetPlayerRadio`
  - `channel`
  - The player's radio channel is published. `0` clears it.
- `pma-voice:clSetPlayerCall`
  - `callId`
  - The player's call channel is published. `0` clears it.
- `pma-voice:radioChangeRejected` — A client's radio channel request is rejected.
- `pma-voice:syncRadioData`
  - `members, ownRadioName`
  - The radio roster is published. `members` maps server IDs to transmitting booleans. `ownRadioName` is a string or `false`.
- `pma-voice:syncCallData`
  - `members`
  - The call roster maps each participant's server ID to `true` when their call microphone is enabled or `false` when muted. Both values indicate membership.
- `pma-voice:addPlayerToRadio`
  - `serverId, name`
  - A player joins the recipient's radio channel.
- `pma-voice:removePlayerFromRadio`
  - `serverId`
  - A player leaves the radio channel. The departing player receives their own removal too.
- `pma-voice:addPlayerToCall`
  - `serverId`
  - A player joins the recipient's call.
- `pma-voice:removePlayerFromCall`
  - `serverId`
  - A player leaves the call. The departing player receives their own removal too.
- `pma-voice:setTalkingOnRadio`
  - `serverId, active`
  - Reports transmissions on your primary frequency, including senders using their secondary radio. Listen to `sky_voice:member` for traffic on your secondary frequency.

### Client requests

The server applies each request to the sending player. Use the client exports for new pma-compatible integrations.

- `pma-voice:setPlayerRadio`
  - `channel`
  - Join a radio channel or leave with `0`. Radio access rules apply.
- `pma-voice:setPlayerCall`
  - `callId`
  - Join a client call when enabled or leave the current call with `0`.
- `pma-voice:setTalkingOnRadio`
  - `active`
  - Start or stop radio transmission for the sender's current radio channel.

## SaltyChat exports

Client:

```lua
local voice = exports.saltychat
voice:SetRadioChannel("LSPD-1", true)         -- primary
voice:SetRadioChannel("Dispatch", false)     -- secondary
voice:SetRadioVolume(0.65)
voice:SetMicClick(false)

local frequency = voice:GetRadioChannel(true)
local distance = voice:GetVoiceRange()
local pluginState = voice:GetPluginState()
```

Server:

```lua
local voice = exports.saltychat
voice:SetPlayerRadioChannel(playerId, "LSPD-1", true)
local members = voice:GetPlayersInRadioChannel("LSPD-1")
voice:RemovePlayerRadioChannel(playerId, "LSPD-1")

voice:AddPlayersToCall("service-call", { caller, recipient })
voice:RemovePlayerFromCall("service-call", caller)
voice:RemovePlayersFromCall("service-call", { recipient })

voice:EstablishCall(caller, recipient)
voice:EndCall(caller, recipient)
```

Use `AddPlayerToCall(id, playerId)` for a single participant. The resource that creates a call manages its membership. `GetPlayerAlive` and `SetPlayerAlive` control the life-state gate. `GetPlayerVoiceRange` and `SetPlayerVoiceRange` read and set a player's effective distance. Pass `nil` to restore the normal server range.

On TeamSpeak, `SetPhoneSpeaker`, `SetPlayerRadioSpeaker` and the client `GetRadioSpeaker` / `SetRadioSpeaker` use the existing nearby speaker routing. `SetRadioTowers({ { x, y, z, range } })` replaces the active tower network for frequencies configured with `Mode = "tower"`.

The older `PlaySound` export can play Sky Voice's bundled `mic_click_on` and `mic_click_off` cues. Radio volume accepts values up to `1.0` for direct playback. Enhanced uses FiveM's voice volume.

### Client export reference

- `GetVoiceRange()`, `GetPluginState()`, `GetMicClick()`, `SetMicClick(enabled)`, `PlaySound(name, loop)` — Ready = `2`, disconnected = `0`. `PlaySound` supports `mic_click_on` and `mic_click_off` (optional `.wav`), with looping off.
- `SetRadioChannel(frequency, primary)`, `GetRadioChannel(primary)` — Use `false` for secondary. Pass `nil`, `false` or `0` to leave. The getter returns string or `nil`.
- `SetRadioVolume(level)`, `GetRadioVolume()`, `SetRadioSpeaker(enabled)`, `GetRadioSpeaker()` — Volume is 0–1 on Legacy and TeamSpeak. Speaker control uses TeamSpeak routing.

### Server export reference

- `GetPlayerAlive(serverId)`, `SetPlayerAlive(serverId, alive)`, `GetPlayerVoiceRange(serverId)`, `SetPlayerVoiceRange(serverId, metres?)` — Alive state gates voice. Omit the range to restore the normal server range.
- `SetPlayerRadioChannel(serverId, frequency, primary)`, `RemovePlayerRadioChannel(serverId, frequency)`, `GetPlayersInRadioChannel(frequency)` — The roster is a list of IDs from both radio slots.
- `EstablishCall(caller, recipient)`, `EndCall(caller, recipient)`, `AddPlayerToCall(id, playerId)`, `AddPlayersToCall(id, players)`, `RemovePlayerFromCall(id, playerId)`, `RemovePlayersFromCall(id, players)` — Call keys belong to the invoking resource. Group setters accept a list or variadic IDs.
- `SetPlayerRadioSpeaker(serverId, enabled)`, `SetPhoneSpeaker(serverId, enabled)`, `SetRadioTowers(towers)` — TeamSpeak. Tower entries are `{ x, y, z, range }`.

## SaltyChat events

Register client-local handlers. Sky Voice uses the selected backend's audio state and pauses its events while the original `saltychat` resource is running. [SaltyChat event reference](https://github.com/SaltyHub-net/saltychat-fivem/blob/2e816b0ce56479ee55e29069747160d27fa2e405/README.md#events)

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

Channels are reported as strings or `nil` after leaving. Both slots can transmit on Enhanced, Legacy and TeamSpeak. The secondary binding starts unbound.

### SaltyChat-style client reads

```lua
local ready = exports.sky_voice:GetPluginState() == 2
local distance = exports.sky_voice:GetVoiceRange()
local primary = exports.sky_voice:GetRadioChannel(true)
local secondary = exports.sky_voice:GetRadioChannel(false)
local volume = exports.sky_voice:GetRadioVolume()
local micClicks = exports.sky_voice:GetMicClick()
```

`GetRadioVolume()` returns a value from `0.0` to `1.0`. See the [TeamSpeak-only API](teamspeak_plugin/README.md#teamspeak-only-api) for Sky Voice connection and status events.

## YaCA Voice

Use channels `1` and `2` for primary and secondary. Frequencies are strings, including decimal frequencies and names such as `"LSPD-1"`. Use `"0"` to leave a frequency.

```lua
-- Client
local voice = exports["yaca-voice"]
voice:enableRadio(true)
voice:changeRadioFrequencyRaw(1, "LSPD-1")
voice:changeRadioFrequencyRaw(2, "101.5")
local frequency = voice:getRadioFrequency(1)
local ready = voice:getPluginState() == "IN_INGAME_CHANNEL"

AddEventHandler("yaca:external:setRadioFrequency", function(channel, frequency)
    UpdateRadio(channel, frequency)
end)

AddEventHandler("yaca:external:isRadioReceiving", function(active, channel, playerId)
    UpdateRadioTraffic(active, channel, playerId)
end)

AddEventHandler("yaca:external:voiceRangeUpdate", function(range, index)
    UpdateSpeakingRange(range, index)
end)
```

```lua
-- Server
local voice = exports["yaca-voice"]
voice:setSecuredRadioFrequency(true, "101", "110")
voice:setPermitRadioFrequency(playerId, true, "101", "110")
voice:setPlayerRadioChannel(playerId, 2, "101.5")

voice:callPlayer(caller, recipient, true)
voice:muteOnPhone(caller, true)
voice:callPlayer(caller, recipient, false)

AddEventHandler("yaca:external:changedRadioFrequency", function(playerId, channel, frequency)
    UpdateRadioAssignment(playerId, channel, frequency)
end)
```

### Client export reference

- `isEnabled()`, `getPluginState()`, `getTeamSpeakUniqueIdentifier()`, `isPlayerTalking(serverId?)` — Reports `IN_INGAME_CHANNEL` when ready, `NOT_CONNECTED` otherwise. The UID is available after a TeamSpeak link.
- `getVoiceRange(serverId?)`, `getVoiceRanges()`, `changeVoiceRange(increase)`, `setVoiceRange(distance)`, `setVoiceRangeChangeAllowedState(allowed)`, `getVoiceRangeChangeAllowedState()`, `setMaxVoiceRange(distance)`, `getMaxVoiceRange()` — Local setters select presets. Pass `-1` to remove the local cap.
- `getMicrophoneMuteState()`, `getMicrophoneDisabledState()`, `getSoundMuteState()`, `getSoundDisabledState()` — Status for the active backend.
- `enableRadio(enabled)`, `isRadioEnabled()`, `changeRadioFrequency(frequency)`, `changeRadioFrequencyRaw(channel, frequency)`, `getRadioFrequency(channel?)`, `radioTalkingStart(active, channel?)` — Use named or decimal strings and `"0"` to leave. Join requests are asynchronous.
- `setActiveRadioChannel(channel)`, `getActiveRadioChannel()`, `setSecondaryRadioChannel(channel)`, `getSecondaryRadioChannel()` — Channels `1` and `2`. Set the secondary slot to `-1` to clear its PTT assignment.
- YaCA's `muteRadioChannel` and `muteRadioChannelRaw` return `false, "unsupported_backend"` through Sky Voice. The `isRadioChannelMuted` compatibility getter returns `false`. Use the slot's volume on supported modes or leave the frequency to stop receiving it.
- `changeRadioChannelVolume(higher)`, `changeRadioChannelVolumeRaw(channel, level)`, `getRadioChannelVolume(channel?)`, `changeRadioChannelStereo()`, `changeRadioChannelStereoRaw(channel, stereo)`, `getRadioChannelStereo(channel?)`, `getRadioSignalStrength()` — Volume is 0–1 on TeamSpeak or shared across both slots on Legacy. Stereo uses `STEREO`, `MONO_LEFT`, `MONO_RIGHT`. Signal is 0–1 for the active slot; TeamSpeak supplies real reception data.
- `isInCall()`, `getCanUseMegaphone()`, `getCurrentMegaphoneState()`, `setCanUseMegaphone(enabled)`, `useMegaphone(enabled)` — The server still checks item, vehicle, seat and job access.

### Server export reference

- `isEnabled()`, `connectToVoice(serverId)`, `getPlayerAliveStatus(serverId)`, `setPlayerAliveStatus(serverId, alive)`, `getPlayerIngameName(serverId)`, `getPlayerTeamSpeakUniqueIdentifier(serverId)` — The name is the FiveM player name. The UID is an empty string while unavailable.
- `getPlayerVoiceRange(serverId)`, `setPlayerVoiceRange(serverId, metres?)`, `getPlayersInRadioFrequency(frequency)`, `setPlayerRadioChannel(serverId, channel, frequency)` — Ranges are in metres. Use slot `1` or `2`. The roster is a list of IDs.
- `setSecuredRadioFrequency(enabled, first, last?)`, `setPermitRadioFrequency(serverId, enabled, first, last?)`, `getSecuredRadioFrequencies()`, `getPermittedRadioFrequencies(serverId)` — Use the last argument for inclusive numeric ranges. Omitting it targets one frequency. Revoking a permit rechecks current radio access.
- `setRadioTowers(towers)`, `resetRadioTowers()`, `getRadioTowers()` — TeamSpeak. Each tower is `{ x, y, z, distance? }`; this changes the server network.
- `callPlayer(caller, recipient, active)`, `callPlayerOldEffect(caller, recipient, active)`, `muteOnPhone(serverId, muted)`, `enablePhoneSpeaker(serverId, enabled)`, `isPlayerInCall(serverId)` — The status is `{ active, peerIds }`. Both call variants use configured Sky Voice audio. Speaker control uses TeamSpeak.

The client also exposes getters for voice presets, talking, microphone, output, plugin state and calls. The range setter selects configured presets. Use the server setter for custom speaking distances. Radio volume, mute and stereo use the audio controls available in the selected backend.

The server exposes `getPlayerAliveStatus`, `setPlayerAliveStatus`, voice range, call peers, radio membership, permitted and secured frequencies, and the reported TeamSpeak UID. Revoke a permit to remove access immediately. Use either the phone's existing SaltyChat call ID or the YaCA player pair to keep one call per participant. `callPlayerOldEffect` uses Sky Voice's configured call audio.

Use `setCanUseMegaphone` and `useMegaphone` with Sky Voice's handheld or vehicle configuration. The server applies the same inventory, vehicle, seat and job checks. `setCanUseMegaphone(true, true)` leaves those checks in force.

### Client events

The following `yaca:external:` notifications are client-local.

```lua
AddEventHandler("yaca:external:voiceRangeUpdate", function(distance, index)
    print("Local range", distance, index)
end)

AddEventHandler("yaca:external:isRadioReceiving", function(active, channel, senderId)
    print("Receiving", active, channel, senderId)
end)

AddEventHandler("yaca:external:pluginInitialized", function(clientId, uid)
    print("TeamSpeak identity linked", clientId)
end)
```

- `voiceRangeUpdate` — `distance, index` with a zero-based index
- `pluginStateChanged` — `state`
- `isTalking`, `muteStateChanged`, `microphoneMuteStateChanged`, `microphoneDisabledStateChanged`, `soundMuteStateChanged`, `soundDisabledStateChanged`, `isRadioEnabled`, `megaphoneState`, `microphoneState` — `active`
- `setRadioFrequency` — `channel, frequency`
- `isRadioTalking` — `active, channel`
- `isRadioReceiving` — `active, channel, senderId`
- `changedActiveRadioChannel`, `changedSecondaryRadioChannel` — `channel`
- `setRadioVolume`, `setRadioChannelStereo` — `channel, value`
- `pluginInitialized` — `teamSpeakClientId, uid` in TeamSpeak mode

### Server events

```lua
AddEventHandler("yaca:external:changedRadioFrequency", function(serverId, channel, frequency)
    print(serverId, channel, frequency)
end)

AddEventHandler("yaca:external:phoneCall", function(caller, recipient, active, effect)
    print("Call changed", caller, recipient, active, effect)
end)
```

The other server-local notifications are `changeMegaphoneState(serverId, enabled)`, `phoneSpeaker(serverId, enabled)` and `playerTeamSpeakIdentifier(serverId, uid)`, with the same `yaca:external:` prefix. TeamSpeak supplies the identity event.

Vendor-specific intercom and ghosting, extra YaCA radio slots, per-player tower overlays and vendor audio packs require an adapted integration. Use the [Sky Voice API](api/shared.md) for new code.

[YaCA reference](https://github.com/yaca-systems/fivem-yaca-typescript#exports) · [SaltyChat reference](https://github.com/SaltyHub-net/saltychat-fivem#exports)
