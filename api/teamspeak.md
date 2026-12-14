# TeamSpeak API

Set `Config.Provider = "teamspeak"` and use the matching Sky Voice plugin. The snapshot reports `backend = "teamspeak"` on either game edition. A FiveM player can have a voice snapshot before the TeamSpeak plugin links. [TeamSpeak setup](../teamspeak_plugin/SERVER_SETUP.md)

For normal radio, phone, moderation and megaphone integrations, start with the [shared quick start](shared.md#quick-start). Use this page when your resource needs TeamSpeak-specific playback or status.

Check [feature availability](shared.md#feature-availability) before presenting optional controls. `callSpeaker`, `radioSpeaker` and `radioCoverage` identify TeamSpeak features on either game edition. Read the player's TeamSpeak state to check the plugin connection.

## Client

### Client exports

Use the shared playback exports for separate radio and telephone levels and output positions.

- `getTeamSpeakState()` returns `{ connected, talking, microphone_enabled?, output_enabled? }`. Connection and talking are booleans. The audio flags are available once the plugin reports them.
- `getRadioSignal(slot?)` returns the [radio signal snapshot](#radio-signal) or `nil`. Omit the slot for `"radio"` or pass `"secondary_radio"`.

These exports are registered in TeamSpeak mode. For integrations that use multiple backends, read the [common voice state](shared.md#client-exports) first.

```lua
local voice = exports.sky_voice
local state = voice:getVoiceState()
if state and state.backend == "teamspeak" and not state.error then
    local status = voice:getTeamSpeakState()
    print("TeamSpeak linked", status.connected, "speaking", status.talking)
    local secondary = voice:getRadioSignal("secondary_radio")
    if secondary then print("Secondary coverage", secondary.coverage) end
end
```

### Client events

```lua
AddEventHandler("sky_voice:teamspeak:connectionChanged", function(connected)
    print("TeamSpeak connection", connected)
end)

AddEventHandler("sky_voice:teamspeak:statusChanged", function(status)
    print("Audio status", status.talking, status.microphone_enabled, status.output_enabled)
end)

AddEventHandler("sky_voice:radioSignalChanged", function(primary, secondary)
    if primary then print("Primary signal", primary.signal) end
    if secondary then print("Secondary signal", secondary.signal) end
end)
```

These notifications are local to the FiveM client. Each radio argument is a snapshot or `false` for an empty slot. The [common client events](shared.md#client-events) report membership, presets and mute state.

## Server

Use [the shared effect export](shared.md#audio-effects) to select a named preset on a player's proximity, radio, call or speaker route. Custom TeamSpeak profiles are defined in [config/effects.lua](../sky_voice/config/effects.lua) and applied by the matching plugin. The [coverage configuration](../teamspeak_plugin/README.md#radio-coverage) starts with the vanilla tower network for both radios.

### Server exports

- `getPlayerTeamSpeakState(serverId)` returns the audio and connection fields listed under Client. Unknown or unlinked players report `connected = false`.
- `getPlayerRadioSignal(serverId, slot?)` reads the [current signal snapshot](#radio-signal) for a linked player.
- `setRadioTowerEnabled(name, enabled)` changes the runtime state of a configured tower. The config determines its next startup state.
- `setPlayerRadioSpeaker(serverId, enabled)` exposes received radio to eligible nearby players. Enabling requires an assigned primary or secondary radio.
- `setPlayerCallSpeaker(serverId, enabled)` exposes the received call to eligible nearby players around the handset. Call it from the resource that owns that player's call.
- `setDefaultChannelMode`, `setRadioChannelMode` and `setCallChannelMode` accept the [same arguments as Enhanced](enhanced.md#server-exports). TeamSpeak routes the audio through whispers and positions spatial channels through its own mixer. The mode still applies to channel members. The speaker exports add a nearby audience.

The setters return `true` or `false, reason`. Use `callSpeaker` or `radioSpeaker` from `getCapabilities()` before calling the respective setter. The radio speaker export is registered in TeamSpeak mode.

```lua
-- Call from an authorized action in your phone resource.
local function setSpeakerphone(playerId, enabled)
    local voice = exports.sky_voice
    local caps = voice:getCapabilities()
    if not caps.ready then return false, caps.error end
    if not caps.callSpeaker then return false, "unsupported_backend" end
    return voice:setPlayerCallSpeaker(playerId, enabled)
end

-- Use a tower name configured on your server.
local function restoreDispatchTower()
    return exports.sky_voice:setRadioTowerEnabled("mission_row", true)
end
```

### Server events

```lua
AddEventHandler("sky_voice:teamspeak:connectionChanged", function(serverId, connected)
    print(serverId, "TeamSpeak linked", connected)
end)

AddEventHandler("sky_voice:teamspeak:playerStatusChanged", function(serverId, status)
    print(serverId, status.talking, status.microphone_enabled, status.output_enabled)
end)
```

These server-local notifications report the plugin link and the client's reported audio status. Base gameplay authorization on the [common server APIs](shared.md#server).

## Integration example

Drive the radio HUD from the current FiveM state and the TeamSpeak signal updates. Reading both on the first frame covers a HUD loaded after the player already joined a frequency.

```lua
local voice = exports.sky_voice

local function updateRadioHud(primary, secondary)
    local state = voice:getVoiceState()
    if not state or state.error or state.backend ~= "teamspeak" then return end
    print("Radio linked", state.teamspeak_connected == true)
    print("Primary", primary and primary.receiving == true,
        "Secondary", secondary and secondary.receiving == true)
end

AddEventHandler("sky_voice:radioSignalChanged", updateRadioHud)
AddEventHandler("sky_voice:teamspeak:connectionChanged", function()
    updateRadioHud(voice:getRadioSignal("radio"), voice:getRadioSignal("secondary_radio"))
end)

local state = voice:getVoiceState()
if state and state.backend == "teamspeak" and not state.error then
    updateRadioHud(voice:getRadioSignal("radio"), voice:getRadioSignal("secondary_radio"))
end
```

Enable the device's speaker from an authorized server-side action. The call stays in its selected 2D or 3D mode. A separate path plays received audio near the player who turns on speakerphone.

```lua
local voice = exports.sky_voice

local function setDeviceSpeaker(playerId, device, enabled)
    local caps = voice:getCapabilities()
    if not caps.ready then return false, caps.error end
    if device == "phone" and not caps.callSpeaker then return false, "unsupported_backend" end
    if device == "radio" and not caps.radioSpeaker then return false, "unsupported_backend" end

    local state = voice:getPlayerVoiceState(playerId)
    if not state or not state.teamspeak_connected then return false, "not_ready" end

    if device == "phone" then
        if state.call == 0 then return false, "not_ready" end
        return voice:setPlayerCallSpeaker(playerId, enabled)
    end
    if device == "radio" then
        return voice:setPlayerRadioSpeaker(playerId, enabled)
    end
    return false, "invalid_setting"
end
```

Wire the phone action in the resource that created the call. Call the radio action from the resource that manages the radio device. Pass `false` on toggle-off or device release. If a button needs confirmation, read `state.call_speaker` or `state.radio_speaker` after the server update.

## Shared

### Radio signal

- `channel` — Numeric room ID from the voice snapshot. For a named compatibility frequency, display its separate frequency string.
- `mode` — `"global"`, `"direct"` or `"tower"` from the server coverage rules.
- `coverage` — Local network coverage from 0 to 100 for global or tower routing. Omitted in direct mode.
- `signal` — Strongest active incoming transmission from 0 to 100. Omitted when idle.
- `receiving` — Whether an incoming transmission produces a signal reading.

Client and server use the same shape. `Player(serverId).state["sky_voice:talking"]` is present while the player's TeamSpeak proximity speech animation is active. Audio flags and state bags are intended for UI and diagnostics.

Use the [common state and events](shared.md) for shared integrations and the [TeamSpeak configuration guide](../teamspeak_plugin/README.md#radio-coverage) for coverage, acoustics, and filters.
