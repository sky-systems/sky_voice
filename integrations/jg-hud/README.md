# JG HUD

For JG HUD 1.5.1. The HUD shows the active speaking range, the configured preset count, local speech and radio transmission.

1. Copy [`client/sky_voice.lua`](client/sky_voice.lua) to `jg-hud/client/sky_voice.lua`.
2. In `jg-hud/config/config.lua`, set `Config.Voice = "sky_voice"`.
3. In `jg-hud/framework/cl-functions.lua`, add this branch at the start of the existing `Framework.Client.IsPlayerTalking()` function. Leave the other providers' branches below it.

   ```lua
   if Config.Voice == "sky_voice" then
       return Framework.CachedPlayerData.isTalking
   end
   ```

Restart JG HUD. Cycle your range, speak and key up the radio to check the HUD.
