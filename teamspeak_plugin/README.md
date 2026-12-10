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

1. Install the matching `sky_voice.ts3_plugin` on Windows and connect to your TS3 server. Select the server and copy the **Server UID** from the **Sky Voice** row in its info pane. Select your gameplay channel and copy its **Channel ID** from the same row.
2. Install `sky_voice` on a FiveM server with OneSync and server-side Node.js 22. In `sky_voice/config/config.lua`, set `Config.Provider = "teamspeak"`. Stop other voice resources in that server profile.
3. In [`sky_voice/config/teamspeak.lua`](../sky_voice/config/teamspeak.lua), set `ServerUid` and `ChannelId` to the values from step 1. Set `ServerAddress` to the address players enter in TeamSpeak, for example `"ts.example.com:9988"`, if the plugin should open the server automatically. Leave it empty to use a TeamSpeak tab the player opens themselves.
4. If the **channel** has a password, set `sky_voice_ts3_channel_password` in `server.cfg` before `ensure sky_voice`. The resource sends it to the player's plugin to enter the channel. The TeamSpeak server handles the channel permissions and password check.
5. To pause in-game voice in support or AFK rooms, list their numeric IDs in `Config.TeamSpeak.ExcludedChannels`. For example, `ExcludedChannels = { 12, 14 }` excludes rooms 12 and 14 from automatic moves. List each room you want to exclude, including any of its subchannels. Leave the gameplay channel ID out of the list.

```cfg
# Optional gameplay channel password
# set sky_voice_ts3_channel_password "YOUR_CHANNEL_PASSWORD"

# For the Enhanced TeamSpeak profile
set sv_voiceChat false
setr sv_mumble false

ensure sky_voice
```

In the Enhanced TeamSpeak profile, leave `voice_internal` and `voice_external_connect` out of `server.cfg`. In the Legacy TeamSpeak profile, the resource disconnects the local Mumble client. To use FiveM's native provider, restore the [edition-specific settings](../README.md#installation) and set `Config.Provider = "native"`.

FiveM calculates which players can hear each other. Before whispering, each plugin matches the TeamSpeak peer to the active FiveM session using a session marker exchanged through TeamSpeak plugin messages.

## Player setup

1. Install `sky_voice.ts3_plugin` and open TeamSpeak 3 for Windows (3.6.0 or later). Enable the Sky Voice addon if needed. Update the plugin and the FiveM resource together.
2. Join the FiveM server. The plugin joins the gameplay channel on the matching TeamSpeak tab automatically. If your server did not set `ServerAddress` or the **TeamSpeak server itself** requires a login password, connect to it in TeamSpeak first.
3. Open `/voice_settings` to change the speaking range, playback and HUD. If voice is unavailable, the status in Voice Settings shows whether the plugin is unreachable, needs an update, or cannot join the TeamSpeak server or gameplay channel.

When you enter an excluded channel, Sky Voice releases in-game routing and restores your usual TeamSpeak audio and nickname. Automatic moves resume once you leave that channel. TeamSpeak's own channel permissions still apply.

## Player names in TeamSpeak

`Config.TeamSpeak.NamePattern` sets the nickname displayed in the gameplay channel. The default is `"[{serverid}] {playername}"`. Supported placeholders are `{serverid}` for the FiveM ID, `{playername}` for the FiveM player name, `{channelid}` for the TeamSpeak channel ID and `{guid}` for a short identifier generated for the voice session. Set `NamePattern = false` to keep the TeamSpeak nickname. The plugin restores the prior nickname when the session ends.

## Test and status

In TeamSpeak, open **Plugins → Sky Voice → Test / Status**. The report appears in the current TeamSpeak tab. It shows the local WebSocket, the FiveM connection, the expected and current TeamSpeak server and channel, the microphone or PTT state, and the number of authorized listeners. Selecting a TeamSpeak user shows the public **Unique ID** of their TeamSpeak identity. The Sky Voice label appears when the plugin has recognized an active voice session for that user.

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

Check `getVoiceState().backend` on the client or `getPlayerVoiceState(playerId).backend` on the server before calling the TeamSpeak-only getters. The connection and status events below are local events. The status values describe the connected client's reported audio state.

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

`connectionChanged` also fires when a linked player disconnects. Use `connected` for connection UI and the existing server-owned call/radio APIs for permission decisions.

## SaltyChat integrations

The existing [SaltyChat compatibility events](../COMPATIBILITY.md#saltychat-events) also work in TeamSpeak mode. In that mode they use the Sky Voice plugin's reported microphone/speaker status and the server's radio activity. For new scripts, use the Sky Voice events above.

## Build the Windows plugin

Use [Zig 0.15.2](https://ziglang.org/download/0.15.2/zig-x86_64-windows-0.15.2.zip), the [TeamSpeak 3 Client Plugin SDK API 26](https://github.com/teamspeak/ts3client-pluginsdk/releases/tag/26) and the [nlohmann/json 3.12.0 single header](https://github.com/nlohmann/json/blob/v3.12.0/single_include/nlohmann/json.hpp). Pass the SDK directory containing `include` and the directory containing `json.hpp`.

```powershell
.\teamspeak_plugin\build.ps1 -Sdk C:\dev\ts3client-pluginsdk -JsonInclude C:\dev\json -Output C:\dev\sky-voice-plugin
```

The script writes `sky_voice.ts3_plugin` to the output directory and uses the version from the FiveM resource manifest.
