# SD Phone

For [SD Phone 1.1.4](https://github.com/Samuels-Development/sd-phone/tree/e9e1f55e33df41d8c9a3beb124bb89d3318757d8). Sky Voice handles calls, call-only mute and the primary radio. The call speaker works in TeamSpeak mode. Call and radio volume follow the active Sky Voice backend. Tune the same displayed frequency in SD Phone and your other Sky Voice radios.

1. Copy [`bridge/client/sky_voice.lua`](bridge/client/sky_voice.lua) and [`bridge/server/sky_voice.lua`](bridge/server/sky_voice.lua) to the same paths inside `sd-phone`.
2. In `sd-phone/configs/voice.lua`, set `Provider = 'auto'` and add this as the first entry in `Resources`.

   ```lua
   { name = 'sky_voice', provider = 'pma-voice' },
   ```

3. In `sd-phone/bridge/client/voice.lua`, add this just above the final `return voice`.

   ```lua
   if RESOURCE == 'sky_voice' then
       require('bridge.client.sky_voice')(voice)
   end
   ```

4. In `sd-phone/bridge/server/voice.lua`, add this just above the final `return voice`.

   ```lua
   if RESOURCE == 'sky_voice' then
       require('bridge.server.sky_voice')(voice)
   end
   ```

Restart SD Phone. Check a call, the Mute button and the radio. In TeamSpeak mode, have a third player check speaker audio near the handset. The stock SD Phone interface can still show the speaker and volume controls on backends where those settings are unavailable.
