# Tuff HUD

For Tuff Advanced HUD 2.0.8. The voice indicator shows your speaking state and maps your range presets to Tuff's three display levels.

1. Copy [`client/bridge/voice/SkyVoice/client.lua`](client/bridge/voice/SkyVoice/client.lua) to the same path inside `tuff-hud`.
2. In `tuff-hud/shared/bridge.lua`, add this as the first entry in `Settings.Voices`.

   ```lua
   { resource = "sky_voice", folder = "SkyVoice", name = "Sky Voice" },
   ```

3. In `tuff-hud/client/modules/status.lua`, replace `local speaking = NetworkIsPlayerTalking(playerId)` with the block below. Leave the next line that assigns `Client.PlayerData.Speaking` in place.

   ```lua
   local speaking
   if Voice and Voice.IsTalking then
       speaking = Voice.IsTalking()
   else
       speaking = NetworkIsPlayerTalking(playerId)
   end
   ```

Restart Tuff HUD. Change your speaking range and check that the indicator turns off when you stop speaking.
