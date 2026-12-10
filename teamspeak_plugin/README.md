# TeamSpeak 3

Set `Config.Provider` to `teamspeak` to use the Sky Voice plugin with a dedicated TeamSpeak channel. Both providers use the same FiveM API.

## Downloads

| File in GitHub Releases | Install on |
| --- | --- |
| `sky_voice-<version>.zip` | The FiveM server. Copy the included `sky_voice` folder to `resources/`. |
| `sky_voice.ts3_plugin` | Each player's TeamSpeak 3 client on Windows x64. |

The release builds both files from the same tag. The FiveM and TeamSpeak sources are in separate folders in this repository. [GitHub Releases](https://github.com/sky-systems/sky_voice/releases)

## Features and settings

| Where | Controls |
| --- | --- |
| **FiveM · Voice Settings** | Speaking range, HUD, radio receive switches, individual radio and call volumes, stereo output per radio. |
| **FiveM · Key bindings** | Primary and secondary radio PTT and range cycling. |
| **FiveM · Voice Management** | Speaking presets, server mutes, and microphone stations. |
| **FiveM · Server configuration** | Provider, gameplay channel, routing interval and speaker range. Radio and call modes come from `Config.EnhancedChannels` or the channel-mode API. |
| **TeamSpeak 3** | Audio devices, microphone mute, voice activation, and TeamSpeak's own PTT binding. |

TeamSpeak carries the audio. The existing FiveM connection carries channel and routing data. The plugin connects to FiveM's NUI over a WebSocket on `127.0.0.1:30129` on the player's PC. The setup requires no public plugin endpoint or reverse proxy.

The server selects proximity, radio and phone recipients using player positions, routing buckets and membership. The plugin sends the audio as TeamSpeak whispers. Allow whispers among players in the gameplay channel. Speaker mode includes eligible nearby listeners at the device holder's position. Spatial mode uses the speaker's position for the channel's own members.

## Server setup

1. Use a FiveM artifact with server-side Node.js 22 and OneSync. Stop other voice resources in this server profile.
2. Create a dedicated channel in TeamSpeak, for example **Ingame**. In an authenticated ServerQuery session, run `use sid=1` for virtual server 1, then `channellist`. Copy the `cid` beside the gameplay channel. Set a channel password in TeamSpeak if you want to restrict manual joins.
3. In `sky_voice/config/config.lua`, set `Config.Provider = "teamspeak"`. In `sky_voice/config/teamspeak.lua`, set [`ServerAddress` and `ChannelId`](../sky_voice/config/teamspeak.lua).
   - `ServerAddress` is what players enter in the TeamSpeak Connect dialog, for example `"ts.example.com"`. Include a custom voice port if needed, for example `"ts.example.com:9988"`.
   - `ChannelId` is the numeric `cid` from step 2, for example `42`.
4. Enable WebQuery for the same TeamSpeak virtual server. Create a key with management scope using an authenticated ServerQuery account that can run `serverinfo`, `clientinfo`, `sendtextmessage`, and `clientmove`. Sky Voice uses that account to verify each player's TeamSpeak identity and move them into the gameplay channel. [TeamSpeak WebQuery setup](https://community.teamspeak.com/t/webquery-discussion-help-3-12-0-onwards/7184)
5. Add the settings below to `server.cfg` before `ensure sky_voice`. `sky_voice_ts3_virtual_server` is the TeamSpeak virtual server ID (`sid`). Set `sky_voice_ts3_channel_password` only for a password-protected gameplay channel. Use server-only `set` for the password and WebQuery key.

```cfg
set sky_voice_ts3_query_url "http://127.0.0.1:10080"
set sky_voice_ts3_query_key "YOUR_WEBQUERY_KEY"
set sky_voice_ts3_virtual_server 1
# Optional gameplay channel password
# set sky_voice_ts3_channel_password "YOUR_CHANNEL_PASSWORD"

# For the Enhanced TeamSpeak profile
set sv_voiceChat false
setr sv_mumble false

ensure sky_voice
```

Use an HTTPS WebQuery origin if TeamSpeak runs on a separate host. The address above is for WebQuery, while `ServerAddress` in the voice config is for the players' TeamSpeak connection. In the Enhanced TeamSpeak profile, leave `voice_internal` and `voice_external_connect` out of `server.cfg`. In the Legacy TeamSpeak profile, the resource disconnects the local Mumble client. To return to native voice, restore the [edition-specific settings](../README.md#installation), set `Config.Provider = "native"`, and restart the server.

## Player setup

1. Install `sky_voice.ts3_plugin` and open TeamSpeak 3 for Windows (3.6.0 or later). Enable the Sky Voice addon if needed.
2. Join the FiveM server. The plugin reuses a connection to the configured TeamSpeak virtual server or opens one automatically. If the **TeamSpeak server itself** requires a login password, connect from the TeamSpeak client first. FiveM handles the gameplay **channel** password on the server.
3. Open `/voice_settings` to change the speaking range, playback and HUD. The HUD shows the TeamSpeak connection status.

## Controls

| Action | Default | Change in |
| --- | --- | --- |
| Speak nearby | TeamSpeak voice activation or your TeamSpeak PTT key | TeamSpeak **Settings → Options → Capture** |
| Primary radio PTT | **Left Alt** · `voice_radio` | FiveM **Settings → Key Bindings → FiveM** |
| Secondary radio PTT | **Caps Lock** · `voice_radio_secondary` | FiveM **Settings → Key Bindings → FiveM** |

Server owners can change both radio defaults under `Config.TeamSpeak.Controls` in [`config/teamspeak.lua`](../sky_voice/config/teamspeak.lua). The primary key also accepts the existing `voice_defaultRadio` server override.

Hold the FiveM radio key to transmit. The plugin opens the TeamSpeak PTT gate while the radio is transmitting and restores it when you release the key. TeamSpeak voice activation follows the player's capture settings. A manual microphone mute and a FiveM server mute still apply while transmitting. [TeamSpeak capture API](https://business.teamspeak.com/features/client-audio-example/)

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

`connectionChanged` also fires when a linked player disconnects. Use `connected` for connection UI and the existing server-owned call/radio APIs for permission decisions. TeamSpeak pairing and WebQuery credentials are internal.

## SaltyChat integrations

The existing [SaltyChat compatibility events](../COMPATIBILITY.md#saltychat-events) also work in TeamSpeak mode. In that mode they use the Sky Voice plugin's reported microphone/speaker status and the server's radio activity. For new scripts, use the Sky Voice events above.

## Build the Windows plugin

Use [Zig 0.15.2](https://ziglang.org/download/0.15.2/zig-x86_64-windows-0.15.2.zip), the [TeamSpeak 3 Client Plugin SDK API 26](https://github.com/teamspeak/ts3client-pluginsdk/releases/tag/26) and the [nlohmann/json 3.12.0 single header](https://github.com/nlohmann/json/blob/v3.12.0/single_include/nlohmann/json.hpp). Pass the SDK directory containing `include` and the directory containing `json.hpp`.

```powershell
.\teamspeak_plugin\build.ps1 -Sdk C:\dev\ts3client-pluginsdk -JsonInclude C:\dev\json -Output C:\dev\sky-voice-plugin
```

The script writes `sky_voice.ts3_plugin` to the output directory and uses the version from the FiveM resource manifest.
