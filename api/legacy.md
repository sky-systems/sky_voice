# Legacy API

Set `Config.Provider = "native"` on a FiveM Legacy server. The voice snapshot reports `backend = "legacy"`. Sky Voice uses the client Mumble voice targets for proximity, radio and calls. [Legacy installation](../README.md#legacy)

For normal radio, phone, moderation and megaphone integrations, start with the [shared quick start](shared.md#quick-start). Use this page when your resource needs Legacy-specific playback or status.

Check [feature availability](shared.md#feature-availability) from either side. `radioVolume` covers both slots and `callVolume` controls the phone. Use `radioStereo` and `submixes` to check whether native audio is enabled.

### Interior proximity and effects

Enable `setr voice_useNativeAudio true` in `server.cfg`. In [config/effects.lua](../sky_voice/config/effects.lua), `Config.InteriorVoice.Legacy` selects the muffling profile for proximity across GTA room and interior boundaries. The shipped profile lowers the level and cuts high frequencies. Radio and telephone have independent defaults. Use [the server effect export](shared.md#audio-effects) for a player's individual route.

## Client

### Client exports

- Use the [common client exports](shared.md#client-exports) to read state, find the two radio key bindings, or suppress the bundled mic clicks.
- `setRadioVolume(percent)`, `setCallVolume(percent)` and their getters control local playback. The range is 0–100. The radio level applies to both frequencies. The setters return no value on success or `false, reason`.
- Use the [PMA Legacy exports](../COMPATIBILITY.md#legacy-proximity-mute-and-submixes) for local microphone range and target overrides, local player mute, custom presets and submixes. Those controls are also exposed under `exports.sky_voice` in Legacy mode.
- Enable `setr voice_useNativeAudio true` in `server.cfg` for submixes and left/right radio output. Players can change each radio's output in Voice Settings or through `setPlaybackOutput`. Use `setPlaybackVolume` for integrations that want a boolean result.

```lua
local voice = exports.sky_voice
local state = voice:getVoiceState()
if state and not state.error and state.backend == "legacy" then
    local ok, reason = voice:setRadioVolume(65)
    if ok == false then print(reason) end
    print("Radio volume", voice:getRadioVolume())
end
```

### Client events

`sky_voice:localModesChanged` is a local notification with no arguments. It fires after a local preset edit or proximity range override changes. Use `LocalPlayer.state.proximity` for the effective local range.

```lua
AddEventHandler("sky_voice:localModesChanged", function()
    local proximity = LocalPlayer.state.proximity
    if proximity then print("Effective range", proximity.distance) end
end)
```

Listen for common [state and profile updates](shared.md#client-events) and the [PMA compatibility events](../COMPATIBILITY.md#pma-voice-events). The submix registration hook fires on initial voice sync. Gate Legacy-only handlers using the current backend.

## Server

### Server exports

Use the [common server exports](shared.md#server) to assign radio and phone channels, set range overrides and moderate voice. Channel playback is managed by Mumble. The three mode setters return `false, "unsupported_backend"` on Legacy.

```lua
local function assignRadio(playerId)
    local voice = exports.sky_voice
    local ok, reason = voice:setPlayerRadio(playerId, 101)
    if not ok then return false, reason end
    return voice:setPlayerSecondaryRadio(playerId, 102)
end
```

### Server events

The [server-local mute event](shared.md#server-events) reports a mute or unmute, including timer expiry. Legacy also sends its [voice roster and member notifications](shared.md#roster-notifications) to participating clients.

## Integration example

Keep call acceptance and hang-up in your server-side phone resource. Start the audio route after both players accept. Use the same resource for all operations on the call.

```lua
local voice = exports.sky_voice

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

local function setMicrophoneMuted(playerId, muted)
    return voice:setPlayerCallMuted(playerId, muted)
end

local function releaseParticipant(playerId, callId)
    local state = voice:getPlayerVoiceState(playerId)
    if state and state.call == callId then
        return voice:setPlayerCall(playerId, 0)
    end
    return true
end
```

On hang-up, call `releaseParticipant` for both connected players. On the client, seed the phone or HUD from `getVoiceState()` and subscribe to `sky_voice:stateChanged`. `call` is the current room ID and `call_muted` is the local player's microphone flag for that room. A player can still listen while their call microphone is muted.

For a Legacy radio integration that owns an audio submix, register it after voice initialization:

```lua
local function registerRadioEffect(submixId)
    local voice = exports.sky_voice
    local state = voice:getVoiceState()
    if not state or state.error or state.backend ~= "legacy" then return end

    voice:registerCustomSubmix(function()
        return { "dispatch_radio", submixId }
    end)
    return voice:setEffectSubmix("radio", submixId)
end
```

Pass a valid submix created by your own resource with Legacy native audio enabled. Call the helper when you have its ID and after initial voice sync. See the [submix callback and return values](../COMPATIBILITY.md#legacy-proximity-mute-and-submixes).

## Shared

The [common snapshot and state bag fields](shared.md#shared) apply. Legacy adds `assignedChannel` and reads `disableProximity` and `submix` from player state. The server snapshot describes the server-assigned range. Local presets and range overrides can change the range used by the client.

[Cfx Mumble configuration and submixes](https://docs.fivem.net/docs/scripting-manual/voice/#submixes)
