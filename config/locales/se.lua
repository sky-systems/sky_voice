VoiceLocales["se"] = {
    language = "sv",
    settings_title = "Röstinställningar",
    management_title = "Rösthantering",
    chat_suggestions = {
        Settings = { help = "Öppna eller stäng röstinställningarna." },
        Admin = { help = "Öppna serverns rösthantering." },
        Microphone = {
            help = "Placera eller ta bort en tillfällig mikrofon.",
            params = {
                { name = "Åtgärd", help = "Använd place eller remove." },
                { name = "Profil", help = "Valfritt för place. Standardprofilen är microphone." }
            }
        },
        Cycle = { help = "Växla till nästa talräckvidd." },
        Volume = {
            help = "Ställ in volymen för radio och samtal.",
            params = { { name = "Volym", help = "0 till 100 procent." } }
        },
        Intent = {
            help = "Ställ in mikrofonens ljudläge.",
            params = { { name = "Läge", help = "Använd speech eller music." } }
        },
        Mute = {
            help = "Tysta en spelare eller aktivera spelarens röst igen.",
            params = {
                { name = "Server-ID", help = "Spelarens ID på servern." },
                { name = "Sekunder", help = "Valfritt. Standard är 900. Ange 0 för att tysta tills vidare." },
                { name = "Anledning", help = "Valfri anledning till att spelaren tystas." }
            }
        }
    },
    personal = "Personligt",
    administration = "Administration",
    mode = "Talräckvidd",
    distances = "Talräckvidder",
    mode_name = "Namn",
    add_mode = "Lägg till räckvidd",
    remove_mode = "Ta bort räckvidd",
    distance_unit = "m",
    default_mode = "Standardläge för tal",
    save = "Spara inställningar",
    saved = "Serverinställningarna har sparats.",
    whisper = "Viska",
    normal = "Normalt",
    shout = "Ropa",
    range_hud_custom = "Anpassad",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Radio",
    hud_secondary_radio = "Sekundärradio",
    hud_radio_connected = "Ansluten",
    hud_call = "Samtal pågår",
    teamSpeakDisconnected = "Väntar på Sky Voice-pluginet i TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volym för sekundärradio",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak frånkopplat",
        muted = "Tystad",
        voice_off = "Röstchatten är av",
        mic_off = "Mikrofonen är av",
        unavailable = "Röst inte tillgänglig"
    },
    hud = "HUD",
    hud_reset = "Återställ",
    hud_range_enabled = "Talräckvidd i HUD",
    hud_range_position = "Talräckviddens placering",
    hud_mute_enabled = "Meddelande om tystad röst",
    hud_mute_position = "Placering av meddelandet",
    hud_positions = {
        ["top-left"] = "Överst till vänster",
        ["top-center"] = "Överst i mitten",
        ["top-right"] = "Överst till höger",
        ["center-left"] = "Mitten till vänster",
        ["center"] = "Mitten",
        ["center-right"] = "Mitten till höger",
        ["bottom-left"] = "Nederst till vänster",
        ["bottom-center"] = "Nederst i mitten",
        ["bottom-right"] = "Nederst till höger"
    },
    cycle = "Voice · Växla talräckvidd",
    push_to_talk = "Voice · Tryck för att tala i radio",
    radio_volume = "Radiovolym",
    call_volume = "Samtalsvolym",
    radio_receive = "Radiomottagning",
    primary_radio = "Primärradio",
    secondary_radio = "Sekundärradio",
    radio_output = "Ljudutgång för primärradio",
    secondary_radio_output = "Ljudutgång för sekundärradio",
    output_left = "Vänster",
    output_center = "Mitten",
    output_right = "Höger",
    close = "Stäng",
    game_settings = "Röstinställningar i FiveM",
    voice_enabled = "Röstchatt",
    mic_enabled = "Mikrofon",
    voice_mode = "Läge för röstchatt",
    voice_activated = "Röstaktiverad",
    voice_ptt = "Tryck för att tala",
    voice_volume = "Volym för röstchatt",
    mic_volume = "Mikrofonvolym",
    mic_sensitivity = "Mikrofonkänslighet",
    echo_cancellation = "Ekosläckning",
    mic_normalization = "Normalisering av mikrofonnivå",
    noise_suppression = "Brusreducering",
    voice_bitrate = "Bithastighet",
    enabled = "På",
    disabled = "Av",
    station = {
        start = "Slå på mikrofonen",
        stop = "Stäng av mikrofonen",
        on = "Mikrofonen är på",
        off = "Mikrofonen är av",
        admin = {
            usage = "Använd /%s place [profil] eller /%s remove.",
            placed = "Tillfällig mikrofon placerad.",
            removed = "Tillfällig mikrofon borttagen.",
            already_here = "Det finns redan en tillfällig mikrofon i närheten.",
            none_nearby = "Ställ dig vid den tillfälliga mikrofonen för att ta bort den.",
            position_unavailable = "Din position är inte tillgänglig. Försök igen när din karaktär har laddats."
        },
        errors = {
            megaphone_station = "Den här mikrofonen är inte tillgänglig.",
            megaphone_station_range = "Gå närmare mikrofonen.",
            megaphone_station_busy = "Någon använder redan mikrofonen.",
            megaphone_busy = "En annan resurs styr din röstförstärkning just nu."
        }
    },
    mute_hud = {
        title = "Röstchatten är tystad",
        duration = "Varaktighet",
        reason = "Anledning",
        unlimited = "Tills vidare",
        no_reason = "Ingen anledning angiven",
        hour = "tim",
        minute = "min",
        second = "s"
    },
    connecting = "Ansluter till röstchatten…",
    errors = {
        not_ready = "Röstchatten ansluter fortfarande.",
        voice_conflict = "pma-voice är fortfarande aktivt.",
        voice_disabled = "Serverns röstchatt är avstängd.",
        mumble_enabled = "Stäng av Mumble-kompatibilitet på Enhanced för att använda Sky Voice.",
        artifact_unsupported = "Den här serverversionen saknar de inbyggda röstfunktionerna för Enhanced.",
        radio_denied = "Du har inte åtkomst till kanalen.",
        radio_output_unavailable = "Det gick inte att ändra radions ljudutgång.",
        invalid_setting = "Ange ett giltigt värde.",
        capacity = "Röstservern kunde inte tilldela en kanal.",
        slow_down = "Vänta en stund.",
        timeout = "Servern bekräftade inte ändringen.",
        admin_denied = "Du har inte behörighet att ändra serverinställningarna.",
        range_edit_disabled = "Servern hanterar talräckvidder i sin konfigurationsfil.",
        call_authorization_required = "Telefonresursen måste godkänna samtalet på servern.",
        unsupported_backend = "Alternativet är inte tillgängligt i det här röstsystemet.",
        invalid_profile = "Ange namn och olika talräckvidder.",
        stale_settings = "Inställningarna ändrades medan du redigerade. De senaste värdena visas.",
        save_failed = "Servern kunde inte spara inställningarna."
    }
}
