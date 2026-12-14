# TeamSpeak 3 server setup for Sky Voice

## TeamSpeak server and gameplay channel

1. Connect to your TeamSpeak 3 server as its administrator. On a new self-hosted server, use the initial **Server Admin** privilege key once in TeamSpeak.
2. Create a permanent channel called **FiveM Gameplay**. Set its capacity to the number of players you want to fit in the game and use an ordinary, unmoderated channel for the first test.
3. Join the gameplay channel from a normal player account. Check that the account can speak and exchange whispers with another normal player before connecting FiveM.

### Network

- **Address and port.** Give players a reachable TeamSpeak address. Self-hosted TS3 uses UDP 9987 by default. Allow inbound UDP on the host and forward the voice port if the server is behind a router.
- **Bind address.** To listen on all IPv4 interfaces, set `voice_ip=0.0.0.0` in the TS3 server configuration. Use the virtual server's actual voice port. The `default_voice_port` setting applies when you create a new server.

### Channels

- **Gameplay.** Set the channel type to Permanent so it keeps its ID. Allow enough clients for the players you want to test.
- **Voice quality.** Start with Opus Voice. The TeamSpeak channel determines the codec and quality.
- **Encryption.** In Edit Virtual Server → Security, use Globally on or Configure per Channel with encryption enabled on the gameplay channel.
- **Passwords.** For a server login password, players first connect in TeamSpeak themselves. For a gameplay channel password, enter the same value in `sky_voice_ts3_channel_password` on FiveM.
- **Lobby, support and AFK.** Put their channel IDs in `ExcludedChannels` to keep regular TeamSpeak voice there and pause automatic moves.

[TeamSpeak voice ports](https://support.teamspeak.com/hc/en-us/articles/360002712257-Which-ports-does-the-TeamSpeak-3-server-use) · [Channel types](https://community.teamspeak.com/t/type-of-channels-in-ts3-client/8031) · [Voice encryption](https://support.teamspeak.com/hc/en-us/articles/360002711378-Does-TeamSpeak-3-encrypt-my-voice-packets)

## Player permissions

Check effective permissions using a regular player identity. You can show permission names under **Tools → Options → Application → Advanced permissions system** in the TeamSpeak 3 client.

- `b_channel_join_permanent`. Allow the player's group to join permanent channels.
- `i_channel_join_power`. Set it at or above the gameplay channel's `i_channel_needed_join_power`.
- `i_client_talk_power`. For a moderated channel, set it at or above the gameplay channel's `i_client_needed_talk_power`.
- `i_client_whisper_power`. Set it at or above the receiving player's `i_client_needed_whisper_power`. Check both directions.
- For admins who skip channel permissions, grant the required whisper power through their server group or a channel-client permission in the gameplay channel.

Players also need to accept incoming whispers from each other in their TeamSpeak whisper settings. Sky Voice uses targeted whispers for proximity, radio and calls in the gameplay channel. Regular TeamSpeak voice is available in excluded channels. [Join permissions](https://community.teamspeak.com/t/how-to-restrict-channel-access-aka-user-join-a-specific-channel/26731) · [Whisper permissions](https://community.teamspeak.com/t/whisper-not-working/37906/10)

### Anti-flood

- Start with your TeamSpeak server's normal anti-flood settings. Sky Voice batches its peer replies, and an unchanged recipient list needs no new whisper-list command.
- If **Test / Status** reports a flood block during a group test, check **Edit Virtual Server → More → Anti-Flood**. Review the server's command threshold with your host and retest with ordinary player accounts.
- TeamSpeak offers `b_client_ignore_antiflood` for a dedicated trusted group. Use it only if your group test shows that an exception is needed. [TeamSpeak flood protection](https://community.teamspeak.com/t/action-currently-not-possible-due-to-spam-protection-please-wait-a-few-seconds-and-try-again/4814)

## Connect FiveM to TeamSpeak

1. Install the matching Windows x64 `sky_voice.ts3_plugin` and join your gameplay channel. Open **Plugins → Sky Voice → Test / Status** and copy the values shown under **Current TS3 server**. The plugin also shows the server UID and channel ID in the corresponding TeamSpeak info panes.
2. Install `sky_voice` on your OneSync FiveM server. Set `Config.Provider = "teamspeak"` on line 4 of [config/config.lua](../sky_voice/config/config.lua#L4). Stop the other voice resources in that server profile.
3. Fill in the existing `Config.TeamSpeak` block in [config/teamspeak.lua](../sky_voice/config/teamspeak.lua#L2-L19). Update `ServerUid` on line 4, `ChannelId` on line 7 and `ExcludedChannels` on line 19.

```lua
Config.TeamSpeak = {
    ServerUid = "YOUR_TEAMSPEAK_SERVER_UID",
    ChannelId = 12,
    ExcludedChannels = { 3, 5 },
    -- Keep the remaining TeamSpeak settings from your file.
}
```

Use the IDs of your own gameplay, support, lobby and AFK channels. Include subchannels individually.
- `NamePattern`. The default `"[{serverid}] {playername}"` uses each player's FiveM ID and name. Set it to `false` to keep their TeamSpeak name.
- `UpdateMs`. Start at 120 milliseconds between voice routing updates.
- `SpeakerDistance`. Start at 8.0 metres for a radio or phone's audible speaker range.

Use the settings below in `server.cfg` before starting the resource.

```cfg
# Optional password for the TeamSpeak gameplay channel
# set sky_voice_ts3_channel_password "YOUR_CHANNEL_PASSWORD"

# For a FiveM Enhanced profile using TeamSpeak
set sv_voiceChat false
setr sv_mumble false

ensure sky_voice
```

In the Enhanced TeamSpeak profile, remove `voice_internal` and `voice_external_connect` from `server.cfg`. On Legacy, the resource disconnects the local Mumble client when TeamSpeak takes over.

## First checks with two players

1. Have both players connect to the TeamSpeak server and FiveM. Confirm that both move into **FiveM Gameplay** and see the expected server and channel under **Test / Status**.
2. With `Config.VoiceTest = true`, open `/voice_test` as an admin. Select the participants and assign both slots or a test call. Close the panel when they are ready to speak. Run `/voice_range` to see the radius at your character's height. Check voice inside and outside it, then test the radio and phone.
3. Test speaker mode near a participant, then mute and unmute one player and try again. Finish in an excluded support channel to check normal TeamSpeak audio and return to gameplay.
4. If a normal player cannot move to the channel, check the channel ID, password, slot count and join permissions. If the move succeeds but audio fails, check both players' whisper permissions, whisper preferences and microphone capture.
