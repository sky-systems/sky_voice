VoiceLocales["en"] = {
    language = "en",
    settings_title = "Voice Settings",
    management_title = "Voice Management",
    chat_suggestions = {
        Settings = { help = "Open or close Voice Settings." },
        Admin = { help = "Open Voice Management for the server." },
        Microphone = {
            help = "Place or remove a temporary microphone station.",
            params = {
                { name = "Action", help = "Use place or remove." },
                { name = "Profile", help = "Optional for place. Defaults to microphone." }
            }
        },
        Cycle = { help = "Switch to the next speaking range." },
        Volume = {
            help = "Set the radio and phone call volume.",
            params = { { name = "Volume", help = "0 to 100 percent." } }
        },
        Intent = {
            help = "Set the microphone audio intent.",
            params = { { name = "Mode", help = "Use speech or music." } }
        },
        Mute = {
            help = "Mute or unmute a player.",
            params = {
                { name = "Server ID", help = "Server ID of the player." },
                { name = "Seconds", help = "Optional. Defaults to 900. Use 0 for an indefinite mute." },
                { name = "Reason", help = "Optional reason for the mute." }
            }
        }
    },
    personal = "Personal",
    administration = "Administration",
    mode = "Speaking range",
    distances = "Speaking ranges",
    mode_name = "Name",
    add_mode = "Add range",
    remove_mode = "Remove range",
    distance_unit = "m",
    default_mode = "Default speaking mode",
    save = "Save settings",
    saved = "Server settings saved.",
    whisper = "Whisper",
    normal = "Normal",
    shout = "Shout",
    range_hud_custom = "Custom",
    range_hud_megaphone = "Megaphone",
    range_hud_microphone = "Microphone",
    hud_radio = "Radio",
    hud_secondary_radio = "Secondary radio",
    hud_radio_connected = "connected",
    hud_call = "Call active",
    teamSpeakDisconnected = "Waiting for the Sky Voice plugin in TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Secondary radio volume",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak disconnected",
        muted = "Muted",
        voice_off = "Voice chat off",
        mic_off = "Microphone off",
        unavailable = "Voice unavailable"
    },
    hud = "HUD",
    hud_reset = "Reset",
    hud_range_enabled = "Speaking range HUD",
    hud_range_position = "Speaking range position",
    hud_mute_enabled = "Mute notice",
    hud_mute_position = "Mute notice position",
    hud_positions = {
        ["top-left"] = "Top left",
        ["top-center"] = "Top center",
        ["top-right"] = "Top right",
        ["center-left"] = "Center left",
        ["center"] = "Center",
        ["center-right"] = "Center right",
        ["bottom-left"] = "Bottom left",
        ["bottom-center"] = "Bottom center",
        ["bottom-right"] = "Bottom right"
    },
    cycle = "Voice · Cycle speaking range",
    push_to_talk = "Voice · Radio push-to-talk",
    radio_volume = "Radio volume",
    call_volume = "Call volume",
    radio_receive = "Radio reception",
    primary_radio = "Primary radio",
    secondary_radio = "Secondary radio",
    radio_output = "Primary radio output",
    secondary_radio_output = "Secondary radio output",
    output_left = "Left",
    output_center = "Center",
    output_right = "Right",
    close = "Close",
    game_settings = "FiveM voice settings",
    voice_enabled = "Voice chat",
    mic_enabled = "Microphone",
    voice_mode = "Voice chat mode",
    voice_activated = "Voice activated",
    voice_ptt = "Push to talk",
    voice_volume = "Voice chat volume",
    mic_volume = "Microphone volume",
    mic_sensitivity = "Microphone sensitivity",
    echo_cancellation = "Echo cancellation",
    mic_normalization = "Mic level normalization",
    noise_suppression = "Noise suppression",
    voice_bitrate = "Bitrate",
    enabled = "On",
    disabled = "Off",
    station = {
        start = "Turn microphone on",
        stop = "Turn microphone off",
        on = "Microphone on",
        off = "Microphone off",
        admin = {
            usage = "Use /%s place [profile] or /%s remove.",
            placed = "Temporary microphone placed.",
            removed = "Temporary microphone removed.",
            already_here = "There is already a temporary microphone nearby.",
            none_nearby = "Stand next to the temporary microphone to remove it.",
            position_unavailable = "Your position is unavailable. Try again once you have spawned."
        },
        errors = {
            megaphone_station = "This microphone station is unavailable.",
            megaphone_station_range = "Move closer to the microphone.",
            megaphone_station_busy = "Someone is already using this microphone.",
            megaphone_busy = "Another resource currently controls your voice amplification."
        }
    },
    mute_hud = {
        title = "Voice chat muted",
        duration = "Duration",
        reason = "Reason",
        unlimited = "Indefinite",
        no_reason = "No reason given",
        hour = "hr",
        minute = "min",
        second = "sec"
    },
    connecting = "Connecting to voice…",
    errors = {
        not_ready = "Voice is still connecting.",
        voice_conflict = "pma-voice is still active.",
        voice_disabled = "Server voice chat is disabled.",
        mumble_enabled = "Disable Enhanced Mumble compatibility to use Sky Voice.",
        artifact_unsupported = "This server build does not provide the Enhanced voice natives.",
        radio_denied = "You do not have access to that channel.",
        radio_output_unavailable = "The radio output could not be changed.",
        invalid_setting = "Enter a valid value.",
        capacity = "The voice server could not allocate a channel.",
        slow_down = "Please wait a moment.",
        timeout = "The server did not confirm the change.",
        admin_denied = "You do not have permission to change server settings.",
        range_edit_disabled = "This server manages speaking ranges in its config file.",
        call_authorization_required = "The phone resource must authorize this call on the server.",
        unsupported_backend = "This option is unavailable on this voice backend.",
        invalid_profile = "Enter names and distinct speaking ranges.",
        stale_settings = "The settings changed while you were editing. The latest values are shown.",
        save_failed = "The server could not save the settings."
    }
}
