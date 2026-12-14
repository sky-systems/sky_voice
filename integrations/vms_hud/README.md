# vms_hud

For vms_hud 1.1.5. The HUD shows your speaking state and range. Three presets use the vendor's `Config.PMAVoiceRanges` values. Other preset counts fill the meter in even steps.

1. Copy [`client/sky_voice.lua`](client/sky_voice.lua) to `vms_hud/client/sky_voice.lua`.
2. In `vms_hud/client/client.lua`, replace `local voice = NetworkIsPlayerTalking(myPlayer)` with `local voice = VmsSkyVoice.IsTalking(myPlayer)`.
3. In the same file, find the `RegisterNUICallback("loaded", ...)` handler. Add `VmsSkyVoice.RefreshRange()` after the `SendNUIMessage` call inside the handler.
4. In `vms_hud/config/config.client.lua`, add the following line at the start of the handlers for `pma-voice:setTalkingMode`, `SaltyChat_VoiceRangeChanged` and `mumble-voip:setHudMode`.

   ```lua
   if VmsSkyVoice.IsActive() then return end
   ```

Restart vms_hud. Change your speaking range and check the meter after reconnecting.
