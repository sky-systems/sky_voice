# TeamSpeak 3

Set `Config.Provider` to `teamspeak` to use the Sky Voice plugin with a dedicated TeamSpeak channel. Both providers use the same FiveM API.

## Downloads

- `sky_voice-<version>.zip` — The FiveM server. Copy the included `sky_voice` folder to `resources/`.
- `sky_voice.ts3_plugin` — Each player's TeamSpeak 3 client on Windows x64.

The release builds both files from the same tag. The FiveM and TeamSpeak sources are in separate folders in this repository. [GitHub Releases](https://github.com/sky-systems/sky_voice/releases)

## Features and settings

- **FiveM · Voice Settings** — Speaking range, HUD, 3D stereo or mono playback, and left, stereo or right output for calls and both radios.
- **FiveM · Key bindings** — Primary and secondary radio PTT and range cycling. Run `/voice_range` to see your speaking radius for three seconds.
- **FiveM · Voice Management** — Speaking presets, server mutes, and microphone stations.
- **FiveM · Server configuration** — Gameplay channel, radio coverage, speaker groups and audio filters. Radio and call playback modes come from `Config.EnhancedChannels` or the channel-mode API.
- **TeamSpeak 3** — Audio devices, microphone mute, voice activation, and TeamSpeak's own PTT binding.

TeamSpeak carries the audio. The existing FiveM connection carries channel and routing data. The plugin connects to FiveM's NUI over a WebSocket on `127.0.0.1:30129` on the player's PC. The setup requires no public plugin endpoint or reverse proxy.

The server selects proximity, radio and phone recipients using player positions, routing buckets and membership. For proximity, it measures the full three-dimensional distance between the characters' world positions. One GTA coordinate unit is treated as one metre. The range preview shows the horizontal cross-section at your character's height. During gameplay the plugin sends TeamSpeak whispers to those recipients. TeamSpeak's regular voice works in excluded channels such as Support and AFK. Speaker mode includes eligible nearby listeners at the device holder's position. Spatial mode uses the speaker's position for the channel's own members.

## Server setup

Follow the [TeamSpeak 3 server setup](SERVER_SETUP.md) for the voice port, gameplay channel, permissions and FiveM configuration.

## Player setup

1. Install `sky_voice.ts3_plugin` and open TeamSpeak 3 for Windows (3.6.0 or later). Enable the Sky Voice addon if needed. Update the plugin and the FiveM resource together.
2. Connect to the server in TeamSpeak and join FiveM. The plugin moves you to the gameplay channel on that TeamSpeak tab. When you leave FiveM, the plugin clears its gameplay whisper routes and keeps your TeamSpeak connection and channel.
3. Open `/voice_settings` to change the speaking range, playback and HUD. If voice is unavailable, the status in Voice Settings shows whether the plugin is unreachable, needs an update, or cannot join the TeamSpeak server or gameplay channel.

When you enter an excluded channel, Sky Voice releases in-game routing and restores your usual TeamSpeak audio and nickname. Automatic moves resume once you leave that channel. TeamSpeak's own channel permissions still apply.

## Player names in TeamSpeak

`Config.TeamSpeak.NamePattern` sets the nickname displayed in the gameplay channel. The default is `"[{serverid}] {playername}"`. Supported placeholders are `{serverid}` for the FiveM ID, `{playername}` for the FiveM player name, `{channelid}` for the TeamSpeak channel ID and `{guid}` for a short identifier generated for the voice session. Set `NamePattern = false` to keep the TeamSpeak nickname. The plugin restores the prior nickname when the session ends.

## Test and status

The Sky Voice menu uses a dark icon on light themes and a light icon on dark themes. Reload the addon after changing the TeamSpeak theme so its menu is registered again.

In TeamSpeak, open **Plugins → Sky Voice → Test / Status**. The report opens in a window with selectable text. It shows the local WebSocket, the FiveM connection, the expected and current TeamSpeak server and channel, the microphone or PTT state, your speaking range in metres, and the number of authorized listeners. Selecting a TeamSpeak user shows the public **Unique ID** of their TeamSpeak identity. The Sky Voice label appears when the plugin has recognized an active voice session for that user.

**Test / Status** includes connection, channel and flood-protection diagnostics. If SaltyChat or YaCA Voice is enabled and loaded, Sky Voice can also warn when you start a FiveM voice session. Disable the other voice plugin under **Tools → Options → Addons → Plugins** before using Sky Voice.

## Updates

Sky Voice checks GitHub when the TeamSpeak plugin starts and every six hours while it stays open. To check manually, use **Plugins → Sky Voice → Check for updates** or the **Check for updates** button in **Test / Status**. The dialog confirms you have the latest version when no newer TeamSpeak package is available. A release notification appears when GitHub has a newer stable version with a `sky_voice.ts3_plugin` asset. Choose **Install update** to download and verify the package. Sky Voice closes TeamSpeak and opens the TeamSpeak 3 Package Installer once the client has exited. Use **Later** to dismiss the notification or **Open GitHub** to get the release manually.

## Controls

- **Speak nearby**
  - TeamSpeak voice activation or your TeamSpeak PTT key
  - TeamSpeak **Settings → Options → Capture**
- **Primary radio PTT**
  - **Left Alt** · `voice_radio`
  - FiveM **Settings → Key Bindings → FiveM**
- **Secondary radio PTT**
  - Unbound · `voice_radio_secondary`
  - FiveM **Settings → Key Bindings → FiveM**

Set the commands under `Config.Commands` and the default keys with `radio_key` and `secondary_radio_key` in the shared [`config/config.lua`](../sky_voice/config/config.lua). The primary key also accepts the `voice_defaultRadio` server override.

Hold the FiveM radio key to transmit. The plugin opens the TeamSpeak PTT gate while the radio is transmitting and restores it when you release the key. TeamSpeak voice activation follows the player's capture settings. A manual microphone mute and a FiveM server mute still apply while transmitting. [TeamSpeak capture API](https://business.teamspeak.com/features/client-audio-example/)

## Radio coverage

Set `Config.TeamSpeak.RadioCoverage` in [config/teamspeak.lua](../sky_voice/config/teamspeak.lua) to apply a default rule, frequency ranges and single-frequency overrides. Both radio slots use the same rules.

- `global` — Eligible frequency members use the configured playback mode at any distance in 2D.
- `direct` — Eligible members in the sender's routing bucket within `Distance` metres of the sender.
- `tower` — Eligible members in the sender's routing bucket when both radios are covered by an enabled tower in the same `Network`. The two players can use different towers. The shipped default uses the vanilla network.

```lua
Config.TeamSpeak.RadioCoverage = {
    Default = { Mode = "global" },
    Channels = {
        [101] = { Mode = "direct", Distance = 800.0, Filter = "radio" },
        [201] = { Filter = "clean" }
    },
    Ranges = {
        { From = 200, To = 299, Mode = "tower", Network = "city", Fade = false }
    }
}

Config.TeamSpeak.RadioTowers = {
    custom_hq = { Network = "city", Position = { x = 440.0, y = -981.0, z = 55.0 }, Distance = 2200.0 }
}
```

The first matching inclusive range overrides `Default`. A `Channels` entry overrides the matching range or default. The example uses the tower network for 201 and applies the clean filter just to that frequency. When switching to direct mode, supply a distance. When switching to tower mode, supply a network.

In direct and tower modes, `Fade` lowers the volume towards the edge of coverage. Set `Fade = false` for constant signal volume. `Filter` sets the receiver's radio preset for a rule. An individual tower can start disabled with `Enabled = false` or be restricted to a routing bucket with `Bucket`. Playback modes still control spatial positioning.

### GTA V tower locations

[config/radio_towers.lua](../sky_voice/config/radio_towers.lua) lists 124 distinct locations from 21 GTA V models, including broadcast towers, fixed antennas, mobile masts and airport masts. The catalogue includes a tower on Cayo Perico. [GTA V placement data](https://github.com/DurtyFree/gta-v-data-dumps#objects-location-dumps) · [Locations by district](https://fam-tools.com/locations/masts-and-towers)

The shipped config enables `VanillaRadioTowers` and sets `Default = { Mode = "tower", Network = "vanilla" }`. Both radios start with a 1,200 m radius per tower. Adjust it with `VanillaRadioTowers.Distance`. Give a custom entry in `RadioTowers` the same network name to relay between custom and GTA V locations. A custom entry with the same key replaces that stock tower. To disable the vanilla network, change any rules that reference it before setting `VanillaRadioTowers.Enabled = false`.

## Announcement speakers

In [config/config.lua](../sky_voice/config/config.lua), define a group in `Config.Megaphone.SpeakerGroups` and set `speaker_group = "festival"` on the existing microphone station.

```lua
Config.Megaphone.SpeakerGroups.festival = {
    filter = "pa",
    speakers = {
        { position = { x = -1748.0, y = -829.0, z = 14.0 }, distance = 45.0, volume = 1.0 },
        { position = { x = -1700.0, y = -804.0, z = 14.0 }, distance = 30.0, volume = 0.8 }
    }
}

Config.Megaphone.Stations.festival_stage.speaker_group = "festival"
```

`distance` is in metres and `volume` runs from `0.0` to `1.0`. Each listener receives the strongest speaker in range in their routing bucket. A group can have one active microphone per bucket. The station releases after a server mute, disconnect, resource stop or when the player leaves its interaction area. Players near the microphone can also hear the speaker at normal proximity range. Stations use the same interaction and server exports.

## Audio filters

Set `Config.TeamSpeak.Filters` for proximity, megaphones, radio, radio speakers, calls, call speakers and announcements. Use `clean` for unfiltered audio, `radio` for radio distortion, `speaker` for a small loudspeaker, `telephone` for a narrower voice band, `pa` for a public-address speaker or `muffled` for a subdued sound. Each frequency and speaker group can choose its own preset. The matching TS3 plugin applies the filter on the receiver.

```lua
Config.TeamSpeak.Filters.Call = "telephone"
Config.TeamSpeak.Filters.RadioSpeaker = "speaker"
```

For custom sounds, add a profile with a `TeamSpeak` section in [config/effects.lua](../sky_voice/config/effects.lua). The preset name works in route defaults, frequency rules and [the per-player effect export](../api/shared.md#audio-effects). Install the matching resource and TeamSpeak plugin together.

### Proximity acoustics

Configure `Config.TeamSpeak.Acoustics` to change proximity voice across rooms, indoor floors or vehicles. By default, different rooms use the muffled preset at 18% volume and a 3-metre height difference indoors silences proximity voice. Vehicle attenuation is off by default. TeamSpeak uses the first matching rule in the order Floors, Rooms, Vehicles. The server checks the routing bucket before applying the proximity effect.

## FiveM API used by both providers

Use the [shared FiveM API](../api/shared.md) for voice state, proximity, both radio slots, calls, moderation and microphones.

## TeamSpeak-only API

The [TeamSpeak API](../api/teamspeak.md) includes client and server examples for connection and audio status, radio coverage, towers, speakerphone and radio speakers.

## SaltyChat integrations

See the [SaltyChat compatibility reference](../COMPATIBILITY.md#saltychat-exports) for the mirrored FiveM exports and events. TeamSpeak mode publishes microphone and output state from the Sky Voice plugin and radio reception from the server's routing.

## Build the Windows plugin

Run the build below from the repository root. Pull requests also build the package in GitHub Actions. [Build and release process](../CONTRIBUTING.md#build-and-release)

Use [Zig 0.15.2](https://ziglang.org/download/0.15.2/zig-x86_64-windows-0.15.2.zip), the [TeamSpeak 3 Client Plugin SDK API 26](https://github.com/teamspeak/ts3client-pluginsdk/releases/tag/26) and the [nlohmann/json 3.12.0 single header](https://github.com/nlohmann/json/blob/v3.12.0/single_include/nlohmann/json.hpp). Pass the SDK directory containing `include` and the directory containing `json.hpp`.

```powershell
.\teamspeak_plugin\build.ps1 -Sdk C:\dev\ts3client-pluginsdk -JsonInclude C:\dev\json -Output C:\dev\sky-voice-plugin
```

The script writes `sky_voice.ts3_plugin` to the output directory and uses the version from the FiveM resource manifest.
