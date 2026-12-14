# D-Phone Paid

For the D-Phone Paid 0.9 Stable 1 config. Compatibility is limited to the PMA options exposed by this build. The protected call scripts leave the actual call-audio path unverified.

1. In `d-phone/config/Config.lua`, use the values from [`voice-config.lua`](voice-config.lua) in the existing export and voice chat settings.
2. Start `sky_voice` before D-Phone. Sky Voice provides the `pma-voice` resource alias.
3. With two players, answer a call, check audio both ways, then hang up.

If the call connects without audio, that D-Phone build needs a vendor-supported server call hook. Keep Sky Voice's `Config.allow_client_calls` off.
