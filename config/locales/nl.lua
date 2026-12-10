VoiceLocales["nl"] = {
    language = "nl",
    settings_title = "Spraakinstellingen",
    management_title = "Spraakbeheer",
    chat_suggestions = {
        Settings = { help = "Open of sluit de spraakinstellingen." },
        Admin = { help = "Open het spraakbeheer van de server." },
        Microphone = {
            help = "Plaats of verwijder een tijdelijke microfoon.",
            params = {
                { name = "Actie", help = "Gebruik place of remove." },
                { name = "Profiel", help = "Optioneel bij place. Het standaardprofiel is microphone." }
            }
        },
        Cycle = { help = "Ga naar het volgende spraakbereik." },
        Volume = {
            help = "Stel het volume van de radio en gesprekken in.",
            params = { { name = "Volume", help = "0 tot 100 procent." } }
        },
        Intent = {
            help = "Stel de audiomodus van de microfoon in.",
            params = { { name = "Modus", help = "Gebruik speech of music." } }
        },
        Mute = {
            help = "Demp een speler of hef de demping op.",
            params = {
                { name = "Server-ID", help = "Server-ID van de speler." },
                { name = "Seconden", help = "Optioneel. Standaard 900. Gebruik 0 om zonder eindtijd te dempen." },
                { name = "Reden", help = "Optionele reden voor de demping." }
            }
        }
    },
    personal = "Persoonlijk",
    administration = "Beheer",
    mode = "Spraakbereik",
    distances = "Spraakbereiken",
    mode_name = "Naam",
    add_mode = "Bereik toevoegen",
    remove_mode = "Bereik verwijderen",
    distance_unit = "m",
    default_mode = "Standaardspraakmodus",
    save = "Instellingen opslaan",
    saved = "Serverinstellingen opgeslagen.",
    whisper = "Fluisteren",
    normal = "Normaal",
    shout = "Roepen",
    range_hud_custom = "Aangepast",
    range_hud_megaphone = "Megafoon",
    range_hud_microphone = "Microfoon",
    hud_radio = "Radio",
    hud_secondary_radio = "Secundaire radio",
    hud_radio_connected = "Verbonden",
    hud_call = "Gesprek actief",
    teamSpeakDisconnected = "Wachten op de Sky Voice-plug-in in TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volume secundaire radio",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak niet verbonden",
        muted = "Gedempt",
        voice_off = "Spraakchat uit",
        mic_off = "Microfoon uit",
        unavailable = "Spraak niet beschikbaar"
    },
    hud = "HUD",
    hud_reset = "Herstellen",
    hud_range_enabled = "HUD voor spraakbereik",
    hud_range_position = "Positie van spraakbereik",
    hud_mute_enabled = "Dempingsmelding",
    hud_mute_position = "Positie van dempingsmelding",
    hud_positions = {
        ["top-left"] = "Linksboven",
        ["top-center"] = "Middenboven",
        ["top-right"] = "Rechtsboven",
        ["center-left"] = "Linksmidden",
        ["center"] = "Midden",
        ["center-right"] = "Rechtsmidden",
        ["bottom-left"] = "Linksonder",
        ["bottom-center"] = "Middenonder",
        ["bottom-right"] = "Rechtsonder"
    },
    cycle = "Voice · Wissel van spraakbereik",
    push_to_talk = "Voice · Indrukken om via de radio te praten",
    radio_volume = "Radiovolume",
    call_volume = "Gespreksvolume",
    radio_receive = "Radio-ontvangst",
    primary_radio = "Primaire radio",
    secondary_radio = "Secundaire radio",
    radio_output = "Uitvoer primaire radio",
    secondary_radio_output = "Uitvoer secundaire radio",
    output_left = "Links",
    output_center = "Midden",
    output_right = "Rechts",
    close = "Sluiten",
    game_settings = "FiveM-spraakinstellingen",
    voice_enabled = "Spraakchat",
    mic_enabled = "Microfoon",
    voice_mode = "Spraakchatmodus",
    voice_activated = "Spraakgestuurd",
    voice_ptt = "Indrukken om te praten",
    voice_volume = "Spraakchatvolume",
    mic_volume = "Microfoonvolume",
    mic_sensitivity = "Microfoongevoeligheid",
    echo_cancellation = "Echo-onderdrukking",
    mic_normalization = "Niveaunormalisatie microfoon",
    noise_suppression = "Ruisonderdrukking",
    voice_bitrate = "Bitsnelheid",
    enabled = "Aan",
    disabled = "Uit",
    station = {
        start = "Microfoon inschakelen",
        stop = "Microfoon uitschakelen",
        on = "Microfoon ingeschakeld",
        off = "Microfoon uitgeschakeld",
        admin = {
            usage = "Gebruik /%s place [profiel] of /%s remove.",
            placed = "Tijdelijke microfoon geplaatst.",
            removed = "Tijdelijke microfoon verwijderd.",
            already_here = "Er staat al een tijdelijke microfoon in de buurt.",
            none_nearby = "Ga naast de tijdelijke microfoon staan om deze te verwijderen.",
            position_unavailable = "Je locatie is niet beschikbaar. Probeer het opnieuw zodra je personage is geladen."
        },
        errors = {
            megaphone_station = "Deze microfoon is niet beschikbaar.",
            megaphone_station_range = "Ga dichter bij de microfoon staan.",
            megaphone_station_busy = "Iemand gebruikt deze microfoon al.",
            megaphone_busy = "Een andere resource regelt momenteel je stemversterking."
        }
    },
    mute_hud = {
        title = "Spraakchat gedempt",
        duration = "Duur",
        reason = "Reden",
        unlimited = "Zonder eindtijd",
        no_reason = "Geen reden opgegeven",
        hour = "u",
        minute = "min",
        second = "s"
    },
    connecting = "Verbinden met spraakchat…",
    errors = {
        not_ready = "De spraakchat maakt nog verbinding.",
        voice_conflict = "pma-voice is nog actief.",
        voice_disabled = "De spraakchat van de server is uitgeschakeld.",
        mumble_enabled = "Schakel Mumble-compatibiliteit in Enhanced uit om Sky Voice te gebruiken.",
        artifact_unsupported = "Deze serverversie heeft de native spraakfuncties van Enhanced nog niet.",
        radio_denied = "Je hebt geen toegang tot dat kanaal.",
        radio_output_unavailable = "De radio-uitvoer kon niet worden gewijzigd.",
        invalid_setting = "Voer een geldige waarde in.",
        capacity = "De spraakserver kon geen kanaal toewijzen.",
        slow_down = "Wacht even.",
        timeout = "De server heeft de wijziging niet bevestigd.",
        admin_denied = "Je hebt geen toestemming om de serverinstellingen te wijzigen.",
        range_edit_disabled = "Deze server beheert spraakbereiken in het configuratiebestand.",
        call_authorization_required = "De telefoonresource moet dit gesprek op de server autoriseren.",
        unsupported_backend = "Deze optie is niet beschikbaar in dit spraaksysteem.",
        invalid_profile = "Voer namen en verschillende spraakbereiken in.",
        stale_settings = "De instellingen zijn gewijzigd tijdens het bewerken. Je ziet nu de nieuwste waarden.",
        save_failed = "De server kon de instellingen niet opslaan."
    }
}
