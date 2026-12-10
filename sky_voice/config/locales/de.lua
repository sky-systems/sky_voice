VoiceLocales["de"] = {
    language = "de",
    settings_title = "Voice Settings",
    management_title = "Voice Management",
    chat_suggestions = {
        Settings = { help = "Öffnet oder schließt die Voice-Einstellungen." },
        Admin = { help = "Öffnet die Voice-Verwaltung für den Server." },
        Microphone = {
            help = "Platziert oder entfernt ein temporäres Mikrofon.",
            params = {
                { name = "Aktion", help = "Nutze place oder remove." },
                { name = "Profil", help = "Optional bei place. Standard ist microphone." }
            }
        },
        Cycle = { help = "Wechselt zur nächsten Sprechreichweite." },
        Volume = {
            help = "Stellt die Lautstärke für Funk und Telefon ein.",
            params = { { name = "Lautstärke", help = "0 bis 100 Prozent." } }
        },
        Intent = {
            help = "Stellt den Mikrofonmodus ein.",
            params = { { name = "Modus", help = "speech für Sprache oder music für Musik." } }
        },
        Mute = {
            help = "Schaltet einen Spieler stumm oder hebt die Stummschaltung auf.",
            params = {
                { name = "Server-ID", help = "Server-ID des Spielers." },
                { name = "Sekunden", help = "Optional. Standard 900, 0 für eine unbefristete Stummschaltung." },
                { name = "Grund", help = "Optionaler Grund für die Stummschaltung." }
            }
        }
    },
    personal = "Persönlich",
    administration = "Administration",
    mode = "Sprechreichweite",
    distances = "Sprechreichweiten",
    mode_name = "Name",
    add_mode = "Reichweite hinzufügen",
    remove_mode = "Reichweite entfernen",
    distance_unit = "m",
    default_mode = "Standard-Sprechmodus",
    save = "Speichern",
    saved = "Servereinstellungen gespeichert.",
    whisper = "Flüstern",
    normal = "Normal",
    shout = "Rufen",
    range_hud_custom = "Individuell",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Funk",
    hud_secondary_radio = "Zweitfunk",
    hud_radio_connected = "verbunden",
    hud_call = "Anruf aktiv",
    teamSpeakDisconnected = "Warte auf das Sky Voice Plugin in TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Zweitfunklautstärke",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak getrennt",
        muted = "Stummgeschaltet",
        voice_off = "Sprachchat aus",
        mic_off = "Mikrofon aus",
        unavailable = "Sprachchat nicht verfügbar"
    },
    hud = "HUD",
    hud_reset = "Zurücksetzen",
    hud_range_enabled = "Reichweitenanzeige",
    hud_range_position = "Position der Reichweitenanzeige",
    hud_mute_enabled = "Stummschaltmeldung",
    hud_mute_position = "Position der Stummschaltmeldung",
    hud_positions = {
        ["top-left"] = "Oben links",
        ["top-center"] = "Oben mittig",
        ["top-right"] = "Oben rechts",
        ["center-left"] = "Mittig links",
        ["center"] = "Mitte",
        ["center-right"] = "Mittig rechts",
        ["bottom-left"] = "Unten links",
        ["bottom-center"] = "Unten mittig",
        ["bottom-right"] = "Unten rechts"
    },
    cycle = "Voice · Sprechreichweite wechseln",
    push_to_talk = "Voice · Funk-Push-to-Talk",
    radio_volume = "Funklautstärke",
    call_volume = "Anruflautstärke",
    radio_receive = "Funkempfang",
    primary_radio = "Primärfunk",
    secondary_radio = "Zweitfunk",
    radio_output = "Primärfunk-Ausgabe",
    secondary_radio_output = "Zweitfunk-Ausgabe",
    output_left = "Links",
    output_center = "Mitte",
    output_right = "Rechts",
    close = "Schließen",
    game_settings = "FiveM-Sprachoptionen",
    voice_enabled = "Sprachchat",
    mic_enabled = "Mikrofon",
    voice_mode = "Sprachchat-Modus",
    voice_activated = "Sprachaktiviert",
    voice_ptt = "Push-to-Talk",
    voice_volume = "Sprachchat-Lautstärke",
    mic_volume = "Mikrofon-Lautstärke",
    mic_sensitivity = "Mikrofon-Empfindlichkeit",
    echo_cancellation = "Echounterdrückung",
    mic_normalization = "Mikrofonpegel-Normalisierung",
    noise_suppression = "Rauschunterdrückung",
    voice_bitrate = "Bitrate",
    enabled = "An",
    disabled = "Aus",
    station = {
        start = "Mikrofon einschalten",
        stop = "Mikrofon ausschalten",
        on = "Mikrofon eingeschaltet",
        off = "Mikrofon ausgeschaltet",
        admin = {
            usage = "Nutze /%s place [Profil] oder /%s remove.",
            placed = "Temporäres Mikrofon platziert.",
            removed = "Temporäres Mikrofon entfernt.",
            already_here = "In der Nähe steht bereits ein temporäres Mikrofon.",
            none_nearby = "Stell dich zum Entfernen direkt ans temporäre Mikrofon.",
            position_unavailable = "Dein Standort ist erst nach dem Spawn verfügbar."
        },
        errors = {
            megaphone_station = "Dieser Mikrofonplatz ist nicht verfügbar.",
            megaphone_station_range = "Stell dich direkt ans Mikrofon.",
            megaphone_station_busy = "Das Mikrofon ist bereits belegt.",
            megaphone_busy = "Ein anderes Script steuert gerade deine Sprachverstärkung."
        }
    },
    mute_hud = {
        title = "Sprachchat stummgeschaltet",
        duration = "Dauer",
        reason = "Grund",
        unlimited = "Unbefristet",
        no_reason = "Kein Grund angegeben",
        hour = "Std.",
        minute = "Min.",
        second = "Sek."
    },
    connecting = "Voice wird verbunden …",
    errors = {
        not_ready = "Voice wird noch verbunden.",
        voice_conflict = "pma-voice ist noch aktiv.",
        voice_disabled = "Der Sprachchat ist auf dem Server deaktiviert.",
        mumble_enabled = "Deaktiviere den Mumble-Kompatibilitätsmodus auf Enhanced.",
        artifact_unsupported = "Dieser Server-Build stellt die Enhanced-Voice-Natives nicht bereit.",
        radio_denied = "Du hast keinen Zugriff auf diesen Kanal.",
        radio_output_unavailable = "Die Funkausgabe konnte nicht gewechselt werden.",
        invalid_setting = "Gib einen gültigen Wert ein.",
        capacity = "Der Voice-Server konnte keinen Kanal anlegen.",
        slow_down = "Warte einen Moment.",
        timeout = "Der Server hat die Änderung nicht bestätigt.",
        admin_denied = "Du darfst die Servereinstellungen nicht ändern.",
        range_edit_disabled = "Dieser Server verwaltet Sprechreichweiten in der Config-Datei.",
        call_authorization_required = "Das Telefonscript muss den Anruf serverseitig freigeben.",
        unsupported_backend = "Diese Option ist mit diesem Voice-System nicht verfügbar.",
        invalid_profile = "Gib Namen und unterschiedliche Sprechreichweiten ein.",
        stale_settings = "Die Einstellungen wurden geändert. Du siehst jetzt die aktuellen Werte.",
        save_failed = "Der Server konnte die Einstellungen nicht speichern."
    }
}
