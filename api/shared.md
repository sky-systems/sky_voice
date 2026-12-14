# Shared Voice API

## Quick start

The same `sky_voice` exports work on Enhanced, Legacy and TeamSpeak for normal proximity, radio, phone and megaphones. A consumer can keep one integration and choose optional playback features later.

```lua
dependency "sky_voice"
```

From an existing server-side action, pass the player's FiveM server ID. Use the same calling resource to clear its call or megaphone.

```lua
local voice = exports.sky_voice

-- Radio device enable or disable.
local function setRadio(playerId, enabled)
    return voice:setPlayerRadio(playerId, enabled and 101 or 0)
end

-- Toggle a megaphone from your existing item handler after checking access.
local function setMegaphone(playerId, enabled)
    if enabled then
        return voice:setPlayerMegaphoneState(playerId, true, "megaphone")
    end
    return voice:setPlayerMegaphoneState(playerId, false)
end
```

For the megaphone, set `Config.Megaphone.Enabled = true`. The shipped `"megaphone"` profile has a 35 m range. Pass a number such as `37.5` for a custom range. An integration using these exports can use its existing inventory or interaction system. For an accepted phone call, assign the same positive ID to both participants using `setPlayerCall`. Clear them with `0` on hang-up. [Complete phone example](#phone-calls)

The setters above return `true` or `false, reason`. On the client, seed your display with `getVoiceState()` and subscribe to `sky_voice:stateChanged` for confirmed changes. [Client example](#client-events)

## Feature availability

`getCapabilities()` takes no arguments and returns a fresh table on both the client and the server. Use the individual flags to decide which controls to show or which optional exports to call. The same integration can run on all three backends.

- `backend` is `"enhanced"`, `"legacy"`, or `"teamspeak"`. On the client it is `nil` until the first server snapshot arrives. TeamSpeak is reported as `"teamspeak"` on either game edition.
- `ready` means the backend passed its startup checks on the server. On the client, it also requires the first successful voice snapshot. When `ready` is `false`, the feature flags are `false` and `error` contains a reason such as `"not_ready"`. When ready, `error` is `nil`. An invalid TeamSpeak server UID or gameplay channel reports `"teamspeak_config_invalid"`. The player's own plugin link is reported by `getVoiceState().teamspeak_connected`.

### Compare voice modes

Enhanced and Legacy use `Config.Provider = "native"`. TeamSpeak runs on either edition with a TeamSpeak 3 server and the matching Sky Voice plugin.

✓ indicates support. A dash marks an unavailable feature. **Config** marks features controlled by the server configuration.

| Feature                                   | FiveM Enhanced     | FiveM Legacy             | TeamSpeak          |
| ----------------------------------------- | ------------------ | ------------------------ | ------------------ |
| Voice transport                           | Cfx voice channels | Mumble                   | TeamSpeak 3        |
| Proximity, range presets and HUD          | ✓                  | ✓                        | ✓                  |
| Server mute and proximity override        | ✓                  | ✓                        | ✓                  |
| In-game server range editing              | Config             | Config                   | Config             |
| Primary and secondary radio with PTT      | ✓                  | ✓                        | ✓                  |
| Radio mic clicks                          | ✓                  | ✓                        | ✓                  |
| Phone calls and call-only mic mute        | ✓                  | ✓                        | ✓                  |
| Megaphones and fixed microphones          | Config             | Config                   | Config             |
| 2D or 3D audio for radio and calls        | ✓                  | —                        | ✓                  |
| Radio volume                              | —                  | One level for both slots | One level per slot |
| Separate call volume                      | —                  | ✓                        | ✓                  |
| Radio output per slot (left/center/right) | —                  | Native Audio             | ✓                  |
| Call output (left/stereo/right)           | —                  | —                        | ✓                  |
| Phone speaker for nearby players          | —                  | —                        | ✓                  |
| Radio speaker for nearby players          | —                  | —                        | ✓                  |
| Radio coverage, towers and live signal    | —                  | —                        | ✓                  |
| PA speaker groups for fixed microphones   | —                  | —                        | Config             |
| Configurable audio effects                | —                  | Native Audio submixes    | TeamSpeak filters  |
| Separation of nearby interior rooms       | Config             | Muffled with Native Audio | Config            |
| Dedicated floor and vehicle acoustics     | —                  | —                        | Config             |
| Outfit-based radio animation              | Config             | Config                   | Config             |
| Vehicle megaphone class and job rules     | Config             | Config                   | Config             |
| 3D stereo or mono for proximity           | —                  | —                        | ✓                  |
| Client-side range override                | —                  | ✓                        | —                  |
| Local mute for individual players         | —                  | ✓                        | —                  |
| TeamSpeak connection status API           | —                  | —                        | ✓                  |

- **Enhanced overall volume.** Set it in FiveM.
- **Legacy Native Audio.** Enable it with `setr voice_useNativeAudio true`.
- **Megaphones, fixed microphones and PA.** Enable `Config.Megaphone.Enabled`. PA playback also needs a speaker group on the microphone station.
- **3D channel audio and device speakers.** A 3D channel positions voices for the channel's members. A device speaker plays received audio to eligible players near the phone or radio.

### Every mode

- **Proximity (`proximity`).** Use the same speaking-range presets, range HUD, and server-side range overrides.
  Players can choose their preset. Server integrations can override a player's range and restore it later.
- **Radio (`radio`, `secondaryRadio`).** Both slots support separate push-to-talk, frequency access checks,
  rosters, and activity events. The secondary key is unbound by default.
- **Phone calls (`phone`).** Assign both participants from the same server resource. Call mute affects only
  that call and leaves proximity and radio available.
- **Moderation.** Use server mutes with an optional duration and reason. Players can customize the mute notice
  and speaking-range HUD positions.
- **Megaphones and fixed microphones (`megaphone`, `fixedMicrophone`).** When `Config.Megaphone.Enabled` is
  on, integrations can use named profiles, custom decimal ranges, and fixed or temporary microphone stations.
  Inventory items, vehicle/job rules, and station interaction are configured separately.
- **Range editing (`rangeEditing`).** Voice Management can save presets when enabled in config and the
  player has the admin permission.
- **Mic clicks and radio animations.** Scripts with their own device tones can suppress Sky Voice mic clicks. `Config.RadioAnimation` controls both PTT animations and outfit rules.

### FiveM Enhanced

- Uses Cfx server-managed proximity and call/radio channels when `Config.Provider = "native"`.
- **`channelModes`** enables 2D and 3D audio for members of an active radio channel or call.
  The server can set defaults for future rooms. Both default to 2D.
- **`interiorIsolation`** reports whether native proximity voice uses a separate channel for each GTA room and routing bucket.
- Players set overall voice playback volume in FiveM. Local radio/call volume, left/right balance,
  Mumble submixes, live tower signal and device speakers are unavailable on this backend.

### FiveM Legacy

- Uses Mumble when `Config.Provider = "native"`. Sky Voice still manages memberships, access, mutes and
  server range overrides through the same public APIs.
- **`radioVolume` and `callVolume`** expose two playback levels. One radio level applies to both slots.
- With `setr voice_useNativeAudio true`, **`radioStereo`** enables left, center or right independently for
  each radio slot and **`submixes`** enables custom Mumble effects.
- **`voiceEffects`** enables named effect profiles. **`interiorMuffling`** reports whether nearby voice gets a muffled profile across GTA room boundaries.
- **`localProximityOverride`** allows local range overrides and **`localPlayerMute`** allows muting a
  specific player on the listening client.

### TeamSpeak on Enhanced or Legacy

- Set `Config.Provider = "teamspeak"` and use the matching plugin. The backend reports `"teamspeak"` on
  either edition. **`teamSpeakStatus`** enables the plugin status exports. Use `teamspeak_connected`
  in the player snapshot for the personal plugin link.
- **`channelModes`** enables 2D and 3D radio and calls. A 3D channel positions the incoming voice at the
  speaking player and limits it to eligible members in range.
- **`radioVolume`, `secondaryRadioVolume`, and `callVolume`** expose independent levels for primary,
  secondary and calls. **`radioStereo` and `callStereo`** expose left, center and right output.
- **`callSpeaker` and `radioSpeaker`** play received audio around the player holding the phone or radio.
  Nearby players can hear that device without joining its call or radio channel.
- **`radioCoverage`** exposes the live primary/secondary signal and tower controls. Configure global,
  direct-distance or tower coverage for all frequencies, ranges or individual channels. The shipped defaults use the GTA tower network.
- **`announcementSpeakers`** uses configured output positions for a fixed microphone when megaphones
  are enabled. The same ordinary megaphone exports also work in native voice.
- **`voiceEffects`** enables named filters. The server config also controls proximity acoustics for vehicles, rooms and floors.
  Players can turn positional proximity playback on or off in Voice Settings.

Read capabilities when the interface opens. Refresh on `sky_voice:stateChanged` when the initial sync completes or the player's device state changes. Use player state to show whether a speaker is on. On the first spawn or after a restart, wait for the state change when `ready` is false. TeamSpeak integrations can also read `teamspeak_connected` to display the plugin connection.

```lua
local voice = exports.sky_voice

-- Read this when opening your phone UI or after a voice state update.
local function getPhoneVoiceControls()
    local caps = voice:getCapabilities()
    local state = voice:getVoiceState()
    local inCall = state ~= nil and state.call ~= 0

    return {
        showSpeaker = caps.callSpeaker,
        canToggleSpeaker = caps.callSpeaker and inCall,
        speakerOn = state ~= nil and state.call_speaker == true
    }
end
```

Run the matching action on the server from the resource that owns the call. Check the action's return value and update the phone display from the confirmed player state.

```lua
-- Call from your existing authorized phone action.
local function setSpeakerphone(playerId, enabled)
    local voice = exports.sky_voice
    local caps = voice:getCapabilities()
    if not caps.ready then return false, caps.error end
    if not caps.callSpeaker then return false, "unsupported_backend" end
    return voice:setPlayerCallSpeaker(playerId, enabled)
end
```

For radio speakers, use `radioSpeaker` and `setPlayerRadioSpeaker`. See [TeamSpeak server exports](teamspeak.md#server-exports) for the membership requirements and [channel modes](enhanced.md#server-exports) for spatial audio within a call or radio frequency.

## Integration checklist

1. Read the initial snapshot and attach your client listeners. Validate membership through your own phone or dispatch system on the server.
2. Assign or clear channels using the supporting server export. User-facing controls update when `sky_voice:stateChanged` reflects the change.
3. Remove assignments when a device is taken away or a call ends. Clear mic click suppression when your device becomes unavailable.

- `nil` snapshot — The player does not have a voice snapshot yet. Wait for the first update or check the connection on the server.
- `false, "radio_denied"` — Channel check or secured frequency permit rejected the join.
- `false, "radio_same_channel"` — Primary and secondary point to the same frequency.
- `false, "call_busy"` — The current call is held in another resource's namespace or by a client-only adapter.
- `false, "unsupported_backend"` — Gate the action with the corresponding flag from `getCapabilities()`.

## Client

### Client exports

- [`getCapabilities()`](#feature-availability) reports the supported features after the first voice snapshot. You can query it before the player joins any radio channel or call.
- `getVoiceState()` returns a shallow copy of the current [snapshot](#voice-state) or `nil` before the first update.
- `getRadioCommand(slot?)` returns the configured press command, including `+`. The default slot is `"radio"`. Pass `"secondary_radio"` for its separate binding. Replace `+` with `-` for release.
- `setRadioMicClicksSuppressed(suppressed)` takes a boolean and returns a boolean. Integrations with their own device tones can suppress Sky Voice mic clicks while that radio is available. Pass `false` on release. Suppression is scoped to the calling resource and cleared when it stops.

```lua
local voice = exports.sky_voice
local primary = voice:getRadioCommand()
local secondary = voice:getRadioCommand("secondary_radio")
print("Radio bindings", primary, secondary)

-- Call both when your radio device becomes available or unavailable.
local function setDeviceAvailable(available)
    return voice:setRadioMicClicksSuppressed(available)
end
```

### HUD voice status

`getHudVoiceState()` returns `ready`, `talking`, `backend`, `range` in metres, the one-based `mode`, the total `modes`, `muted`, both radio channel IDs and `radio_active`. Empty radio slots are zero. `setHudVoiceUpdates(enabled)` subscribes the calling client resource to speech changes through `sky_voice:hudChanged`. The event also fires when the visible HUD state changes, including local range edits, radio and mute. Events from the same frame are combined. The getter is safe to call before the first voice snapshot.

```lua
local voice = exports.sky_voice

local function updateVoice()
    local state = voice:getHudVoiceState()
    SendNUIMessage({ action = "voiceStatus", state = state })
end

AddEventHandler("sky_voice:hudChanged", updateVoice)
AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= GetCurrentResourceName() and resource ~= "sky_voice" then return end
    if GetResourceState("sky_voice") ~= "started" then return end
    voice:setHudVoiceUpdates(true)
    updateVoice()
end)
```

A subscription is removed when its resource stops. When your HUD expects the PMA range and PTT events, see the [HUD compatibility paths](../COMPATIBILITY.md#hud-and-phone-setup).

### Playback controls

- `getPlaybackSettings()` returns `radio`, `secondary_radio` and `call` entries. Each entry contains
  `volume` in percent and the selected `output`. Use the flags to decide which entries can be changed.
- `setPlaybackVolume(kind, percent)` uses `"radio"`, `"secondary_radio"` or `"call"`.
  Pass a value from 0 to 100. Only use the second slot directly when `secondaryRadioVolume` is enabled.
- `setPlaybackOutput(kind, side)` accepts `"left"`, `"center"` or `"right"`. Check `radioStereo` or
  `callStereo`, depending on the device.
- `setSecondaryRadioChannel(frequency)` also waits for server confirmation and access checks. Pass
  `0` to leave the slot. Use the server assignment exports for an inventory or dispatch integration
  with its own access policy.

The setters return `true` or `false, reason`. A successful local playback edit is saved on the client.
The legacy PMA-style volume exports keep their original return values.

```lua
local voice = exports.sky_voice
local caps = voice:getCapabilities()
if caps.radioVolume then
    local ok, reason = voice:setPlaybackVolume("radio", 60)
    if not ok then print(reason) end
end
```

### Client events

```lua
local function updateVoice(state)
    if not state or state.error then return end
    local proximity = LocalPlayer.state.proximity
    local distance = proximity and proximity.distance or state.distance
    print(("Range %.1f m, radio %s, call %s"):format(distance, state.radio, state.call))
end

AddEventHandler("sky_voice:stateChanged", updateVoice)
updateVoice(exports.sky_voice:getVoiceState())

AddEventHandler("sky_voice:profileChanged", function()
    print("Server speaking presets received")
end)

AddEventHandler("sky_voice:adminChanged", function(readId)
    print("Administration reply", readId)
end)

RegisterNetEvent("sky_voice:megaphoneDenied", function(reason)
    if source ~= 65535 then return end
    print("Portable megaphone request denied", reason)
end)
```

The first three are local notifications. `readId` is set for explicit administration reads. The megaphone denial is sent by the server to the client of the built-in portable controls. Legacy also emits [`sky_voice:localModesChanged`](legacy.md#client-events).

### Settings requests

Use server exports for authoritative call and radio assignments. A custom player menu can use one request ID per action and read the matching response. The server validates the mode and rate-limits changes.

```lua
local requestId = 0

RegisterNetEvent("sky_voice:state", function(state, replyId, failure)
    if source ~= 65535 or replyId ~= requestId then return end
    print("Selected preset", state.mode, failure)
end)

local function selectPreset(modeIndex)
    requestId = requestId + 1
    TriggerServerEvent("sky_voice:settings", requestId, "mode", modeIndex)
end
```

`"radio"` and `"call"` take numeric IDs and use the sender's access rules. TeamSpeak accepts the boolean `"radio_speaker"` request for the sender. Use the actual PTT binding from `getRadioCommand()` so the device follows the normal press and release flow.

### Administration requests

```lua
RegisterNetEvent("sky_voice:admin:state", function(profile, requestId, failure, readId)
    if source ~= 65535 then return end
    print(profile and profile.revision, requestId, failure, readId)
end)

local function saveProfile(requestId, profile)
    TriggerServerEvent("sky_voice:admin:save", requestId, {
        revision = profile.revision,
        modes = profile.modes,
        default_mode = profile.default_mode
    })
end

TriggerServerEvent("sky_voice:admin:read", 1)
```

The server requires `sky_voice.admin` and enabled in-game editing. Read the current profile before saving. `modes` contains entries with `name`, `distance` and optional `label`. For a new preset, send its label and distance and let the server assign the name. `default_mode` is one-based. If the reply is `stale_settings`, read the latest revision and reapply your edit. `sky_voice:profile(profile)` is the server's broadcast of the saved profile. The resource's initialization, PTT and NUI transport are owned by the resource.

### Radio activity

Listen locally to `sky_voice:radioActivity(active, slot)` for the player's PTT transition.
The slot is `"radio"` or `"secondary_radio"`. The server roster events below report remote members.

```lua
AddEventHandler("sky_voice:radioActivity", function(active, slot)
    print(slot, active and "transmitting" or "idle")
end)
```

### Roster notifications

```lua
RegisterNetEvent("sky_voice:roster", function(kind, room, members)
    if source ~= 65535 then return end
    for playerId, active in pairs(members) do print(kind, room, playerId, active) end
end)

RegisterNetEvent("sky_voice:member", function(kind, room, playerId, active)
    if source ~= 65535 then return end
    print(kind, room, playerId, active)
end)
```

Radio rosters cover `"radio"` and `"secondary_radio"`. A member value is the current transmit flag. Legacy and TeamSpeak also emit call rosters through this event. For calls, the value is whether the participant can transmit in the call. A `nil` member update means the player left. Use the [PMA events](../COMPATIBILITY.md#server-notifications) for a call roster on Enhanced.

## Server

### Server exports

[`getCapabilities()`](#feature-availability) reports server-wide options without a player ID. `getPlayerVoiceState(serverId)` returns a [server snapshot](#voice-state) or `nil` before that player has voice state. Most server setters return `true` or `false, reason`. Each section gives the exceptions and ownership rules.

### Radio

- `setPlayerRadio(serverId, channel)` — Assign or clear the primary slot.
- `setPlayerSecondaryRadio(serverId, channel)` — Assign or clear the secondary slot. Both slots support separate PTT.
- `getPlayersInRadioChannel(channel, includeListeners?)` — Map of FiveM server IDs to transmitting booleans. Pass `true` to include secondary members. `GetPlayersInRadioChannel` is an alias. An unknown frequency returns an empty table.
- `addChannelCheck(channel, callback)` — A truthy callback result allows the joining server ID. Replaces the check for that frequency.
- `removeChannelCheck(channel)` — Remove the caller's check. Stopping its resource removes it too.
- `overrideRadioNameGetter(resourceName, callback)` — Set a callback for display names on future primary joins. Receives the server ID and returns a string. The first parameter is retained for compatibility. Ownership comes from the invoking resource.

Use positive finite numbers, including decimals, and `0` to leave a slot. The same frequency cannot occupy both slots. Promoting the current secondary to primary clears the secondary slot. Registered checks and secured frequency rules apply to both client joins and server assignments. Access changes while a callback is running can return `slow_down`.

```lua
local voice = exports.sky_voice
local dispatchMember = {} -- Populate from your own server-side access policy.

voice:addChannelCheck(101, function(playerId)
    return dispatchMember[playerId] == true
end)

local function assignFrequencies(playerId)
    local ok, reason = voice:setPlayerRadio(playerId, 101)
    if not ok then return false, reason end
    return voice:setPlayerSecondaryRadio(playerId, 102.5)
end
```

The first assignment stays active if the second one fails. `addChannelCheck` and `overrideRadioNameGetter` return no value on success or `false, "invalid_setting"`. `removeChannelCheck` returns no value. A name callback can return up to 128 bytes. Sky Voice uses the FiveM name if the callback is missing or fails.

### Phone calls

- `setPlayerCall(serverId, callId)` adds a participant to the caller's room. Use an ID greater than 0 and at most 2147483647. Assign all participants from the same resource. Pass `0` to leave.
- `setPlayerCallMuted(serverId, muted)` controls a participant's microphone for the caller's room. The player can still listen and use proximity and radio.
- Enhanced and TeamSpeak can [change a call's audio mode](enhanced.md#server-exports). TeamSpeak also exposes [speakerphone](teamspeak.md#server-exports).

```lua
local voice = exports.sky_voice

-- Run after both participants accept in your phone system.
local function connectCall(callId, caller, recipient)
    local ok, reason = voice:setPlayerCall(caller, callId)
    if not ok then return false, reason end

    ok, reason = voice:setPlayerCall(recipient, callId)
    if not ok then
        voice:setPlayerCall(caller, 0)
        return false, reason
    end
    return true
end
```

At hang-up, clear each participant's call from the same phone resource. A room held by another resource can return `call_busy`. A mute for an absent room can return `not_ready`. Stopping the owning resource clears its calls. Client-only phone adapters need `Config.allow_client_calls = true` to join positive IDs in their separate client namespace. A client can request `0` to leave.

### Device speakers

A device speaker plays someone else's remote voice around the player holding the phone or radio. For example, when Ben puts Alice's call on speaker, a player next to Ben can hear Alice without joining the call.

- **Sky Voice with TeamSpeak** — Both are available through the [server exports](teamspeak.md#server-exports).
- **Sky Voice with native Enhanced** — Channel members can use [3D playback](enhanced.md#server-exports) from the original speaker's position. Device speakers for bystanders are unavailable.
- **Sky Voice with native Legacy** — Mumble carries nearby voice, radio and calls. Device speakers for bystanders are unavailable.

Use the same call and radio membership exports for every backend. Check [`callSpeaker` or `radioSpeaker`](#feature-availability) before offering the corresponding button. Read `call_speaker` or `radio_speaker` from the player state to show whether it is on.

### Audio effects

Server export `setPlayerVoiceEffect(serverId, route, preset)` sets the effect listeners hear for a player's voice on a route. Check `getCapabilities().voiceEffects` before using it. Define custom presets in [config/effects.lua](../sky_voice/config/effects.lua). Legacy requires Native Audio. TeamSpeak requires the matching Sky Voice plugin.

- Both backends support `"Proximity"`, `"Megaphone"`, `"Radio"` and `"Call"`.
- TeamSpeak also supports `"RadioSpeaker"`, `"CallSpeaker"` and `"Announcement"`.
- Pass `false` to release your override. The calling server resource owns its override per player and route. An override from another resource returns `false, "effect_busy"`. The override also clears when its owner stops or the player disconnects.
- A player without voice state returns `false, "not_ready"`. An unknown preset or invalid argument returns `false, "invalid_setting"`. Unsupported routes and backends return `false, "unsupported_backend"`.

```lua
local function setDisguise(playerId, enabled)
    local voice = exports.sky_voice
    if not voice:getCapabilities().voiceEffects then return false, "unsupported_backend" end
    return voice:setPlayerVoiceEffect(playerId, "Proximity", enabled and "disguise" or false)
end
```

### Speaking distance and mutes

```lua
local voice = exports.sky_voice

local function setTemporaryRange(playerId, active)
    if active then return voice:setPlayerProximityOverride(playerId, 8.5) end
    return voice:setPlayerProximityOverride(playerId)
end

local function muteForFiveMinutes(playerId, moderatorId, reason)
    return voice:setPlayerMuted(playerId, true, 300, moderatorId, reason)
end
```

`setPlayerProximityOverride(serverId, distance?)` accepts a number from 0.5 m to `Config.max_proximity_distance` (50.0 m by default). It takes precedence over an active amplifier and the preset. Omit the distance or pass `nil` to release it.

`setPlayerMuted(serverId, muted, seconds?, moderator?, reason?)` takes a boolean and a duration from 0 to 86400 whole seconds. The export defaults to `0` for an indefinite mute. Pass `false` to unmute. The reason is optional UTF-8, trimmed to 160 characters for the mute notice. The optional moderator ID is passed to the server event.

### Death voice and scoped mutes

- `isPlayerDead(serverId)` reads Sky Voice's current death/downed status on the server. It returns false for a player without voice state.
- `setPlayerDead(serverId, dead)` sets or clears the calling resource's death override using the configured default behavior.
- `setPlayerDeathVoiceMode(serverId, mode)` accepts `"listen"`, `"none"`, `"full"` or `false` to release the caller's override. A second resource cannot replace an active medical override. Releasing it restores automatic detection.
- On Enhanced, `"none"` requires `SetPlayerDeafInVoiceChannel`. A script requesting this mode on an older build receives `false, "unsupported_backend"`. If the configured default is `"none"`, the server logs a warning and uses `"listen"` until FXServer is updated.
- `setPlayerMuteOverride(serverId, enabled)` toggles a temporary outgoing mute owned by the calling resource. It combines with death and moderation restrictions and clears on resource stop or player disconnect. It does not create an admin notice or a moderation timer.
- The server-local event `sky_voice:playerDeathChanged(serverId, dead, mode)` fires when the effective status or mode changes. The third argument is `false` while no death mode is applicable.

```lua
local voice = exports.sky_voice
-- Call from the authoritative medical code when a player enters or leaves the downed state.
local function setUnconscious(playerId, unconscious)
    return voice:setPlayerDeathVoiceMode(playerId, unconscious and "listen" or false)
end
```

### Megaphones and microphones

- `setPlayerMegaphone(serverId, profileOrDistance?)` — Apply a named profile or custom distance. An omitted value or `false` releases an amplifier owned by the caller.
- `setPlayerMegaphoneState(serverId, enabled, profileOrDistance?)` — Pass `true` and a profile name or numeric range to activate. Pass `false` to release.
- `setPlayerMegaphoneStation(serverId, stationId)` — Activate a specific fixed or temporary microphone within its interaction area.
- `getMegaphoneStations()` — Snapshot keyed by station ID, with `position`, `radius`, `profile`, `interact` and optional `bucket` and `speaker_group`.

```lua
local voice = exports.sky_voice

local function setMegaphoneActive(playerId, active)
    if active then return voice:setPlayerMegaphoneState(playerId, true, 37.5) end
    return voice:setPlayerMegaphoneState(playerId, false)
end

local function useFestivalMicrophone(playerId)
    return voice:setPlayerMegaphoneStation(playerId, "festival_stage")
end
```

The feature requires `Config.Megaphone.Enabled`. Custom numeric distances range from 0.5 m to `Config.Megaphone.MaxCustomDistance` (150.0 m by default). Use the same calling resource to release the amplifier. Station access checks include the player's routing bucket, distance and current occupancy. Leaving the radius or changing buckets releases an active station. [Megaphone setup](../README.md#megaphones-and-microphones)

### Server events

```lua
AddEventHandler("pma-voice:playerMuted", function(playerId, moderatorId, muted, seconds)
    local state = exports.sky_voice:getPlayerVoiceState(playerId)
    print(playerId, moderatorId, muted, seconds, state and state.mute_reason)
end)
```

The server-local event fires when `setPlayerMuted` or the mute command changes a mute, including timed expiry. The [compatibility reference](../COMPATIBILITY.md) lists vendor-specific notifications.

## Shared

### Voice state

- `backend` — `"enhanced"`, `"legacy"` or `"teamspeak"`.
- `teamspeak_error` — Optional server bridge startup error. The capability export includes it in `error` when TeamSpeak is selected.
- `mode`, `mode_name` — One-based server preset index and stable preset name.
- `distance`, `proximity_overridden` — Server speaking range in metres and the server override flag.
- `radio`, `secondary_radio`, `call` — Numeric room IDs. `0` means unassigned.
- `radio_frequency`, `secondary_radio_frequency` — Optional name of a compatibility radio frequency. Named rooms use internal numeric IDs in the room fields.
- `transmitting`, `secondary_transmitting`, `call_muted` — Server-confirmed PTT for each slot and active call microphone mute.
- `muted`, `mute_duration`, `mute_reason` — Server mute flag and optional reason and duration. `0` is indefinite.
- `megaphone`, `megaphone_station`, `interactive_station` — Active profile or `"custom"`, station ID, and ID when using the built-in interaction.
- `bucket` — Current OneSync routing bucket.
- `teamspeak_connected`, `teamspeak_legacy` — Present and true when the plugin is linked, or when TeamSpeak runs with a Legacy client, respectively.
- `radio_speaker`, `call_speaker` — Present and true while that TeamSpeak speaker mode is active.
- `error`, `error_detail` — Optional initialization failure and extra detail. [Initialization errors](#initialization-errors)

For a shared Lua file, branch on the execution side. `serverId` is required on the server.

```lua
local function voiceSnapshot(serverId)
    if IsDuplicityVersion() then
        return exports.sky_voice:getPlayerVoiceState(serverId)
    end
    return exports.sky_voice:getVoiceState()
end
```

### Player state bags

- `proximity` contains the client's effective range as `{ index, distance, mode }`. `index` is one-based and `mode` is the display label.
- `radioChannel`, `callChannel`, `radioActive` and `muted` expose PMA-compatible readings. `radioActive` describes primary PTT.
- `disableRadio` is a bitmask. Nonzero blocks local PTT. The resource also reads `isDead` as a local radio gate.
- `voiceIntent` starts as `"speech"`. Legacy can set `"music"` using the audio intent command.
- `radio`, `secondary_radio`, `call`, `click_on` and `click_off` hold local playback preferences in percent.
- Legacy sets `assignedChannel` to the player's default Mumble channel and reads `disableProximity` and `submix`. TeamSpeak publishes `sky_voice:talking` for proximity speech animation.

Read `LocalPlayer.state` on the client or `Player(serverId).state` where the player state is available. Use server exports and your own server-side rules to decide channel membership and access.

### Initialization errors

- `voice_conflict` identifies another running voice resource or native Enhanced voice enabled in a TeamSpeak profile. The optional detail is `saltychat_active`, `yaca_active` or `teamspeak_native_conflict`.
- `voice_disabled`, `mumble_enabled` and `artifact_unsupported` describe Enhanced configuration or missing server natives.
- `invalid_setting` can indicate an invalid configured provider.
- `capacity` means Enhanced could not allocate a required channel.
- `not_ready` can occur during initialization or when a requested room does not exist. The client retries initial synchronization.

[Enhanced API](enhanced.md) · [Legacy API](legacy.md) · [TeamSpeak API](teamspeak.md) · [Compatibility](../COMPATIBILITY.md)
