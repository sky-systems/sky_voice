VoiceLocales["cz"] = {
    language = "cs",
    settings_title = "Nastavení hlasu",
    management_title = "Správa hlasu",
    chat_suggestions = {
        Settings = { help = "Otevře nebo zavře nastavení hlasu." },
        Admin = { help = "Otevře správu hlasu serveru." },
        Microphone = {
            help = "Umístí nebo odstraní dočasný mikrofon.",
            params = {
                { name = "Akce", help = "Použij place nebo remove." },
                { name = "Profil", help = "Volitelné pro place. Výchozí profil je microphone." }
            }
        },
        Cycle = { help = "Přepne na další dosah hlasu." },
        Volume = {
            help = "Nastaví hlasitost vysílačky a hovorů.",
            params = { { name = "Hlasitost", help = "0 až 100 procent." } }
        },
        Intent = {
            help = "Nastaví zvukový režim mikrofonu.",
            params = { { name = "Režim", help = "Použij speech nebo music." } }
        },
        Mute = {
            help = "Ztlumí hráče nebo zruší jeho ztlumení.",
            params = {
                { name = "ID na serveru", help = "ID hráče na serveru." },
                { name = "Sekundy", help = "Volitelné. Výchozí hodnota je 900. Pro ztlumení na dobu neurčitou použij 0." },
                { name = "Důvod", help = "Volitelný důvod ztlumení." }
            }
        }
    },
    personal = "Osobní",
    administration = "Správa",
    mode = "Dosah hlasu",
    distances = "Dosahy hlasu",
    mode_name = "Název",
    add_mode = "Přidat dosah",
    remove_mode = "Odebrat dosah",
    distance_unit = "m",
    default_mode = "Výchozí režim hlasu",
    save = "Uložit nastavení",
    saved = "Nastavení serveru bylo uloženo.",
    whisper = "Šepot",
    normal = "Normální",
    shout = "Křik",
    range_hud_custom = "Vlastní",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Vysílačka",
    hud_secondary_radio = "Vedlejší vysílačka",
    hud_radio_connected = "Připojeno",
    hud_call = "Probíhá hovor",
    teamSpeakDisconnected = "Čeká se na doplněk Sky Voice v TeamSpeaku 3.",
    teamSpeakSecondaryVolume = "Hlasitost druhé vysílačky",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak odpojen",
        muted = "Ztlumeno",
        voice_off = "Hlasový chat je vypnutý",
        mic_off = "Mikrofon je vypnutý",
        unavailable = "Hlas není dostupný"
    },
    hud = "HUD",
    hud_reset = "Obnovit výchozí",
    hud_range_enabled = "Dosah hlasu na HUDu",
    hud_range_position = "Umístění dosahu hlasu",
    hud_mute_enabled = "Oznámení o ztlumení",
    hud_mute_position = "Umístění oznámení o ztlumení",
    hud_positions = {
        ["top-left"] = "Vlevo nahoře",
        ["top-center"] = "Nahoře uprostřed",
        ["top-right"] = "Vpravo nahoře",
        ["center-left"] = "Vlevo uprostřed",
        ["center"] = "Uprostřed",
        ["center-right"] = "Vpravo uprostřed",
        ["bottom-left"] = "Vlevo dole",
        ["bottom-center"] = "Dole uprostřed",
        ["bottom-right"] = "Vpravo dole"
    },
    cycle = "Voice · Přepnout dosah hlasu",
    push_to_talk = "Voice · Mluvit přes vysílačku podržením tlačítka",
    radio_volume = "Hlasitost vysílačky",
    call_volume = "Hlasitost hovorů",
    radio_receive = "Příjem vysílačky",
    primary_radio = "Hlavní vysílačka",
    secondary_radio = "Vedlejší vysílačka",
    radio_output = "Zvukový výstup hlavní vysílačky",
    secondary_radio_output = "Zvukový výstup vedlejší vysílačky",
    output_left = "Vlevo",
    output_center = "Uprostřed",
    output_right = "Vpravo",
    close = "Zavřít",
    game_settings = "Nastavení hlasu FiveM",
    voice_enabled = "Hlasový chat",
    mic_enabled = "Mikrofon",
    voice_mode = "Režim hlasového chatu",
    voice_activated = "Aktivace hlasem",
    voice_ptt = "Mluvení podržením tlačítka",
    voice_volume = "Hlasitost hlasového chatu",
    mic_volume = "Hlasitost mikrofonu",
    mic_sensitivity = "Citlivost mikrofonu",
    echo_cancellation = "Potlačení ozvěny",
    mic_normalization = "Normalizace úrovně mikrofonu",
    noise_suppression = "Potlačení šumu",
    voice_bitrate = "Datový tok",
    enabled = "Zapnuto",
    disabled = "Vypnuto",
    station = {
        start = "Zapnout mikrofon",
        stop = "Vypnout mikrofon",
        on = "Mikrofon je zapnutý",
        off = "Mikrofon je vypnutý",
        admin = {
            usage = "Použij /%s place [profil] nebo /%s remove.",
            placed = "Dočasný mikrofon byl umístěn.",
            removed = "Dočasný mikrofon byl odstraněn.",
            already_here = "V blízkosti už je dočasný mikrofon.",
            none_nearby = "Postav se k dočasnému mikrofonu, který chceš odstranit.",
            position_unavailable = "Tvoje poloha není dostupná. Zkus to znovu po vstupu postavy do hry."
        },
        errors = {
            megaphone_station = "Tento mikrofon není dostupný.",
            megaphone_station_range = "Přistup blíž k mikrofonu.",
            megaphone_station_busy = "Tento mikrofon už někdo používá.",
            megaphone_busy = "Zesílení tvého hlasu právě řídí jiný skript."
        }
    },
    mute_hud = {
        title = "Hlasový chat byl ztlumen",
        duration = "Doba trvání",
        reason = "Důvod",
        unlimited = "Na dobu neurčitou",
        no_reason = "Bez uvedeného důvodu",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Připojování k hlasovému chatu…",
    errors = {
        not_ready = "Připojení k hlasovému chatu ještě probíhá.",
        voice_conflict = "pma-voice je stále aktivní.",
        voice_disabled = "Hlasový chat je na serveru vypnutý.",
        mumble_enabled = "Pro použití Sky Voice vypni kompatibilitu s Mumble na Enhanced.",
        artifact_unsupported = "Tato verze serveru neposkytuje nativní funkce hlasu pro Enhanced.",
        radio_denied = "K tomuto kanálu nemáš přístup.",
        radio_output_unavailable = "Zvukový výstup vysílačky se nepodařilo změnit.",
        invalid_setting = "Zadej platnou hodnotu.",
        capacity = "Hlasový server nemohl přidělit kanál.",
        slow_down = "Chvíli počkej.",
        timeout = "Server změnu nepotvrdil.",
        admin_denied = "Nemáš oprávnění měnit nastavení serveru.",
        range_edit_disabled = "Server spravuje dosahy hlasu v konfiguračním souboru.",
        call_authorization_required = "Telefonní skript musí hovor povolit na serveru.",
        unsupported_backend = "Tato volba není v tomto hlasovém systému dostupná.",
        invalid_profile = "Zadej názvy a různé dosahy hlasu.",
        stale_settings = "Nastavení se během úprav změnilo. Zobrazují se nejnovější hodnoty.",
        save_failed = "Server nemohl nastavení uložit."
    }
}
