# LB Phone

For LB Phone 2.9.3. Select `sky_voice` as the voice system in LB Phone. The adapter uses LB Phone's existing call, volume and speech hooks.

1. In `lb-phone/shared/functions.lua`, add this as the first entry in the existing `voiceScripts` list, inside the `Config.Voice.System == "auto"` block.

   ```lua
   {"sky_voice", "sky_voice"},
   ```

2. Copy the settings from [`voice-config.lua`](voice-config.lua) into `lb-phone/config/config.lua` after the `VOICE OPTIONS` block.
3. Append the contents of [`voice-client.lua`](voice-client.lua) to `lb-phone/client/custom/functions/voice.lua`.
4. In `sky_voice/config/config.lua`, keep `Config.PhoneIntegrations.LBPhone` enabled and `Config.allow_client_calls = false`. Use the resource name `lb-phone`.

The supplied config selects `sky_voice` explicitly. Set `Config.Voice.System = "auto"` if LB Phone should pick the first running provider instead.

LB Phone keeps its existing handset controls. Sky Voice confirms answered calls through LB Phone's server export. This setup uses regular calls with LB's nearby audio and speaker processing disabled. [LB Phone server exports](https://docs.lbscripts.com/phone/exports/server-exports/#isincall)

Restart LB Phone. With two players, answer a call, check audio both ways, mute and unmute from the handset, then hang up.
