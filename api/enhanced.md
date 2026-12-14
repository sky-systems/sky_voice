# Enhanced API

Set `Config.Provider = "native"` on a FiveM Enhanced server. The voice snapshot reports `backend = "enhanced"`. FiveM manages channel membership and 3D proximity. [Enhanced installation](../README.md#enhanced)

For normal radio, phone, moderation and megaphone integrations, start with the [shared quick start](shared.md#quick-start). Use this page when your resource needs Enhanced-specific playback or status.

Check [feature availability](shared.md#feature-availability) from either side. Use `channelModes` to offer a 2D or 3D selector for server-managed channels.

### Interior proximity

`Config.InteriorVoice.Enhanced` in [config/effects.lua](../sky_voice/config/effects.lua) enables separate proximity channels for the outdoors and for each reported GTA interior room in a routing bucket. A player's GTA client supplies its interior and room data. The server owns channel membership and speaking range. Regular radio and calls keep their configured routing and playback modes. Legacy Mumble submixes and the custom effect export are unavailable on native Enhanced.

## Client

### Client exports

Use `getVoiceState()` to read the current state and `getRadioCommand(slot?)` to get either PTT binding. Players change overall playback volume in FiveM. [Common client exports](shared.md#client-exports)

```lua
local state = exports.sky_voice:getVoiceState()
if state and state.backend == "enhanced" and not state.error then
    print("Radio frequencies", state.radio, state.secondary_radio)
end
```

### Client events

Listen locally for `sky_voice:stateChanged` to update your HUD after the server confirms the change. The same event also reports speaking distance, radio and call membership, and server mutes.

```lua
AddEventHandler("sky_voice:stateChanged", function(state)
    if not state or state.error or state.backend ~= "enhanced" then return end
    print("Radio PTT", state.transmitting, state.secondary_transmitting)
end)
```

## Server

### Server exports

- `setDefaultChannelMode(kind, mode, maxDistance?)` changes the default for future `"radio"` or `"call"` rooms.
- `setRadioChannelMode(channel, mode, maxDistance?)` changes an active radio room.
- `setCallChannelMode(callId, mode, maxDistance?)` changes an active call owned by your resource.
- `setPlayerProximityOverride(serverId, distance?)` applies a server-owned speaking distance in metres. Omit the distance to restore the current preset or amplifier. [Proximity contract](shared.md#speaking-distance-and-mutes)

Use `"non-spatial"` for 2D and `"spatial"` for 3D. A 3D room requires a distance greater than zero and at most 512 metres. Spatial playback comes from the speaker's position, is limited by the speaker's own proximity range, and is delivered to eligible room members. The live room setters accept `"default"` to apply the current server default. Each returns `true` or `false, reason`. A missing or unowned room can return `not_ready`. An Enhanced replacement channel can fail with `capacity`.

```lua
local voice = exports.sky_voice

-- Call when your radio system configures the defaults.
local function setRadioDefault()
    return voice:setDefaultChannelMode("radio", "spatial", 25.0)
end

-- Call from the resource that created this active call.
local function setNearbyCall(callId, enabled)
    if enabled then return voice:setCallChannelMode(callId, "spatial", 12.0) end
    return voice:setCallChannelMode(callId, "default")
end
```

### Server events

Use the [shared server events](shared.md#server-events), including the mute notification. Channel mode setters return their result directly. Read channel membership from the client's state event or the server snapshot.

## Integration example

This server-side setup gives a dispatch device a primary 3D channel and a secondary 2D channel. Reserve the frequencies in your own access policy. When a device becomes available, call `equipDispatchRadio` from your authorized inventory or dispatch handler.

```lua
local voice = exports.sky_voice
local primary, secondary = 101, 102

local function equipDispatchRadio(playerId)
    local ok, reason = voice:setPlayerRadio(playerId, primary)
    if not ok then return false, reason end

    ok, reason = voice:setRadioChannelMode(primary, "spatial", 25.0)
    if not ok then return false, reason end

    ok, reason = voice:setPlayerSecondaryRadio(playerId, secondary)
    if not ok then return false, reason end

    return voice:setRadioChannelMode(secondary, "non-spatial")
end

local function leaveDispatchRadio(playerId)
    local ok, reason = voice:setPlayerSecondaryRadio(playerId, 0)
    if not ok then return false, reason end
    return voice:setPlayerRadio(playerId, 0)
end
```

A channel must exist before changing its mode. A mode update applies to everyone in that room, so set it centrally for a frequency shared by several devices. If an operation fails after the player has joined a slot, read `getPlayerVoiceState(playerId)` before retrying or running the leave flow. The UI can use `state.radio`, `state.secondary_radio` and the separate PTT flags to show the actual result.

## Shared

The [common contracts](shared.md) include the client and server snapshots, player state bags, radio, phone and megaphones. Set defaults with `Config.EnhancedChannels.Radio` and `Config.EnhancedChannels.Call`. The shipped mode for both is `"non-spatial"`. Spatial mode keeps the audience within the channel. The TeamSpeak [speakerphone API](teamspeak.md#server-exports) describes nearby playback around a handset.

[Cfx channel modes](https://docs.fivem.net/docs/scripting-manual/voice/#channel-modes) · [Compatibility APIs](../COMPATIBILITY.md)
