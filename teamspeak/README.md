# TeamSpeak 3

Set `Config.Provider` to `teamspeak` to use the Sky Voice plugin with a dedicated TeamSpeak channel. Both providers use the same FiveM API.

## Features and settings

| Where | Controls |
| --- | --- |
| **FiveM · Voice Settings** | Speaking preset, push-to-talk or voice activation, HUD, radio receive switches, independent primary/secondary radio and call volumes, stereo output per radio. |
| **FiveM · Key bindings** | Speaking (`N`), primary radio (`Left Alt`), secondary radio (`Caps Lock`) and range cycling. Server defaults are in `config.lua`. |
| **FiveM · Voice Management** | Edit server speaking presets. The existing mute command, reason, duration and microphone stations also work in TeamSpeak mode. |
| **FiveM · Server configuration** | Provider, default speaking mode, personal overrides, gameplay channel, routing interval and speaker range. Set 2D/3D defaults for radio and calls in `Config.EnhancedChannels` or use the existing channel-mode exports. |
| **TeamSpeak 3** | Audio devices and input level. |

TeamSpeak mode implements 3D proximity and effective megaphone ranges, primary and secondary radio PTT, radio effects, private call recipients, call/radio speakers, and session status and reconnection. Speaker mode adds eligible nearby listeners at the device holder's position. Spatial channel mode instead positions the voice for members of that channel. Dedicated radio towers and room-specific acoustic simulation are outside this prototype.

The broker assigns destinations from the FiveM session, routing bucket, radio membership and call state. The TS3 plugin checks the TeamSpeak identity behind each target and uses individual whispers. Configure the dedicated channel and TS3 whisper permissions for the pilot. This prototype relies on the stock TS3 server and a cooperating plugin for the audio path.

## Server setup

1. Use a FiveM artifact with server-side Node.js 22 and OneSync.
2. On the TS3 server, create a dedicated gameplay voice channel. Enable WebQuery and give a server-only API key access to `serverinfo`, `clientinfo`, `sendtextmessage` and `clientmove` on the selected virtual server.
3. Set `Config.Provider = "teamspeak"`, `Config.TeamSpeak.ServerAddress` to the address players enter in TS3, `Config.TeamSpeak.ChannelId` to the numeric gameplay channel ID and `Config.TeamSpeak.Endpoint` to the public HTTPS origin. Forward `/sky-voice/v1/session` on that origin to the broker's loopback port using your TLS reverse proxy.
4. Stop other voice resources in this profile. Set the private convars in `server.cfg` and start `sky_voice`. Keep the WebQuery key in a server-only convar.

```cfg
set sky_voice_ts3_query_url "http://127.0.0.1:10080"
set sky_voice_ts3_query_key "YOUR_WEBQUERY_KEY"
set sky_voice_ts3_virtual_server 1
set sky_voice_ts3_port 30128

# Enhanced TeamSpeak profile
set sv_voiceChat false
setr sv_mumble false

ensure sky_voice
```

Use HTTPS for WebQuery when it runs on another host. In the Enhanced TeamSpeak profile, leave `voice_internal` and `voice_external_connect` out of the config. In the Legacy TeamSpeak profile the resource disconnects the local Mumble client. To return to native voice, restore the [edition-specific settings](../README.md#installation), set `Config.Provider = "native"` and restart the server.

## Player setup

1. Install `sky_voice.ts3_plugin` and open TeamSpeak 3 for Windows (3.6.0 or later).
2. Join the FiveM server. Sky Voice connects TeamSpeak and joins the gameplay channel automatically.
3. Open `/voice_settings` to change speaking mode, playback and HUD. The HUD shows the connection status.

The plugin applies the speaking mode while linked and restores the TeamSpeak capture preference when it leaves. FiveM PTT works as a dedicated key in either speaking mode.

## FiveM API used by both providers

Use the [Sky Voice API](../README.md#sky-voice-api) for proximity, radio membership, calls, moderation and microphones. These APIs keep the same resource name. For example, a radio device assigns a channel server-side.

```lua
local ok, reason = exports.sky_voice:setPlayerRadio(playerId, 101)
if not ok then print(reason) end
```

## TeamSpeak-only API

Check `getVoiceState().backend` on the client or `getPlayerVoiceState(playerId).backend` on the server before calling the TeamSpeak-only getters. The connection and status events below are local events. The status values describe the paired client's reported audio state.

### Client events

```lua
AddEventHandler("sky_voice:teamspeak:connectionChanged", function(connected)
    UpdateTeamSpeakBadge(connected)
end)

AddEventHandler("sky_voice:teamspeak:statusChanged", function(status)
    UpdateMicrophoneIndicator(status.talking, status.microphone_enabled, status.output_enabled)
end)

local current = exports.sky_voice:getTeamSpeakState()
print(current.connected, current.talking)
```

### Server events and controls

```lua
AddEventHandler("sky_voice:teamspeak:connectionChanged", function(playerId, connected)
    print(("Player %d TeamSpeak connected = %s"):format(playerId, tostring(connected)))
end)

AddEventHandler("sky_voice:teamspeak:playerStatusChanged", function(playerId, status)
    UpdateDispatchIndicator(playerId, status.talking)
end)

-- From the resource that created the player's call.
local ok, reason = exports.sky_voice:setPlayerCallSpeaker(playerId, true)
if not ok then print(reason) end

-- From a server-owned radio integration.
exports.sky_voice:setPlayerRadioSpeaker(playerId, true)

local current = exports.sky_voice:getPlayerTeamSpeakState(playerId)
print(current.connected, current.output_enabled)
```

`connectionChanged` also fires when a linked player disconnects. Use `connected` for connection UI and the existing server-owned call/radio APIs for permission decisions. Pairing codes, tokens and TeamSpeak WebQuery credentials are internal.

## SaltyChat integrations

The existing [SaltyChat compatibility events](../COMPATIBILITY.md#saltychat-events) also work in TeamSpeak mode. In that mode they use the Sky Voice plugin's reported microphone/speaker status and the server's radio activity. For new scripts, use the Sky Voice events above.

## Build the Windows plugin

Use [Zig 0.15.2](https://ziglang.org/download/0.15.2/zig-x86_64-windows-0.15.2.zip), the [TeamSpeak 3 Client Plugin SDK API 26](https://github.com/teamspeak/ts3client-pluginsdk/releases/tag/26) and the [nlohmann/json 3.12.0 single header](https://github.com/nlohmann/json/blob/v3.12.0/single_include/nlohmann/json.hpp). Pass the SDK directory containing `include` and the directory containing `json.hpp`.

```powershell
.\teamspeak\build.ps1 -Sdk C:\dev\ts3client-pluginsdk -JsonInclude C:\dev\json -Output C:\dev\sky-voice-plugin
```

The script writes `sky_voice.ts3_plugin` to the output directory.
