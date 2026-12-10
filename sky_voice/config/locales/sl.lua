VoiceLocales["sl"] = {
    language = "sl",
    settings_title = "Glasovne nastavitve",
    management_title = "Upravljanje glasu",
    chat_suggestions = {
        Settings = { help = "Odpre ali zapre glasovne nastavitve." },
        Admin = { help = "Odpre upravljanje glasu strežnika." },
        Microphone = {
            help = "Postavi ali odstrani začasni mikrofon.",
            params = {
                { name = "Dejanje", help = "Uporabi place ali remove." },
                { name = "Profil", help = "Neobvezno pri place. Privzeti profil je microphone." }
            }
        },
        Cycle = { help = "Preklopi na naslednji doseg govora." },
        Volume = {
            help = "Nastavi glasnost radia in klicev.",
            params = { { name = "Glasnost", help = "Od 0 do 100 odstotkov." } }
        },
        Intent = {
            help = "Nastavi zvočni način mikrofona.",
            params = { { name = "Način", help = "Uporabi speech ali music." } }
        },
        Mute = {
            help = "Utiša igralca ali prekliče utišanje.",
            params = {
                { name = "ID na strežniku", help = "ID igralca na strežniku." },
                { name = "Sekunde", help = "Neobvezno. Privzeto 900. Uporabi 0 za utišanje brez časovne omejitve." },
                { name = "Razlog", help = "Neobvezen razlog za utišanje." }
            }
        }
    },
    personal = "Osebno",
    administration = "Administracija",
    mode = "Doseg govora",
    distances = "Dosegi govora",
    mode_name = "Ime",
    add_mode = "Dodaj doseg",
    remove_mode = "Odstrani doseg",
    distance_unit = "m",
    default_mode = "Privzeti način govora",
    save = "Shrani nastavitve",
    saved = "Nastavitve strežnika so shranjene.",
    whisper = "Šepet",
    normal = "Običajno",
    shout = "Krik",
    range_hud_custom = "Po meri",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Radio",
    hud_secondary_radio = "Drugi radio",
    hud_radio_connected = "Povezan",
    hud_call = "Klic poteka",
    teamSpeakDisconnected = "Čakanje na vtičnik Sky Voice v TeamSpeaku 3.",
    teamSpeakSecondaryVolume = "Glasnost druge postaje",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak ni povezan",
        muted = "Utišano",
        voice_off = "Glasovni klepet je izklopljen",
        mic_off = "Mikrofon je izklopljen",
        unavailable = "Glas ni na voljo"
    },
    hud = "HUD",
    hud_reset = "Ponastavi",
    hud_range_enabled = "Doseg govora na HUD-u",
    hud_range_position = "Položaj dosega govora",
    hud_mute_enabled = "Obvestilo o utišanju",
    hud_mute_position = "Položaj obvestila o utišanju",
    hud_positions = {
        ["top-left"] = "Zgoraj levo",
        ["top-center"] = "Zgoraj na sredini",
        ["top-right"] = "Zgoraj desno",
        ["center-left"] = "Na sredini levo",
        ["center"] = "Na sredini",
        ["center-right"] = "Na sredini desno",
        ["bottom-left"] = "Spodaj levo",
        ["bottom-center"] = "Spodaj na sredini",
        ["bottom-right"] = "Spodaj desno"
    },
    cycle = "Voice · Preklopi doseg govora",
    push_to_talk = "Voice · Pritisni za govor po radiu",
    radio_volume = "Glasnost radia",
    call_volume = "Glasnost klicev",
    radio_receive = "Radijski sprejem",
    primary_radio = "Glavni radio",
    secondary_radio = "Drugi radio",
    radio_output = "Izhod zvoka glavnega radia",
    secondary_radio_output = "Izhod zvoka drugega radia",
    output_left = "Levo",
    output_center = "Sredina",
    output_right = "Desno",
    close = "Zapri",
    game_settings = "Glasovne nastavitve FiveM",
    voice_enabled = "Glasovni klepet",
    mic_enabled = "Mikrofon",
    voice_mode = "Način glasovnega klepeta",
    voice_activated = "Aktivacija z glasom",
    voice_ptt = "Pritisni za govor",
    voice_volume = "Glasnost glasovnega klepeta",
    mic_volume = "Glasnost mikrofona",
    mic_sensitivity = "Občutljivost mikrofona",
    echo_cancellation = "Odpravljanje odmeva",
    mic_normalization = "Normalizacija ravni mikrofona",
    noise_suppression = "Zmanjšanje šuma",
    voice_bitrate = "Bitna hitrost",
    enabled = "Vklopljeno",
    disabled = "Izklopljeno",
    station = {
        start = "Vklopi mikrofon",
        stop = "Izklopi mikrofon",
        on = "Mikrofon je vklopljen",
        off = "Mikrofon je izklopljen",
        admin = {
            usage = "Uporabi /%s place [profil] ali /%s remove.",
            placed = "Začasni mikrofon je postavljen.",
            removed = "Začasni mikrofon je odstranjen.",
            already_here = "V bližini je že začasni mikrofon.",
            none_nearby = "Stopi do začasnega mikrofona, da ga odstraniš.",
            position_unavailable = "Tvoj položaj ni na voljo. Poskusi znova, ko je lik v igri."
        },
        errors = {
            megaphone_station = "Ta mikrofon ni na voljo.",
            megaphone_station_range = "Približaj se mikrofonu.",
            megaphone_station_busy = "Nekdo že uporablja ta mikrofon.",
            megaphone_busy = "Ojačanje tvojega glasu trenutno upravlja drug vir."
        }
    },
    mute_hud = {
        title = "Glasovni klepet je utišan",
        duration = "Trajanje",
        reason = "Razlog",
        unlimited = "Brez časovne omejitve",
        no_reason = "Razlog ni naveden",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Povezovanje z glasovnim klepetom…",
    errors = {
        not_ready = "Povezava z glasovnim klepetom se še vzpostavlja.",
        voice_conflict = "pma-voice je še vedno aktiven.",
        voice_disabled = "Glasovni klepet je na strežniku izklopljen.",
        mumble_enabled = "Za uporabo Sky Voice izklopi združljivost z Mumble v Enhanced.",
        artifact_unsupported = "Ta različica strežnika ne vsebuje vgrajenih glasovnih funkcij Enhanced.",
        radio_denied = "Nimaš dostopa do tega kanala.",
        radio_output_unavailable = "Zvočnega izhoda radia ni bilo mogoče spremeniti.",
        invalid_setting = "Vnesi veljavno vrednost.",
        capacity = "Glasovni strežnik ni mogel dodeliti kanala.",
        slow_down = "Počakaj trenutek.",
        timeout = "Strežnik ni potrdil spremembe.",
        admin_denied = "Za spreminjanje nastavitev strežnika nimaš dovoljenja.",
        range_edit_disabled = "Strežnik upravlja dosege govora v konfiguracijski datoteki.",
        call_authorization_required = "Telefonski vir mora odobriti klic na strežniku.",
        unsupported_backend = "Ta možnost ni na voljo v tem glasovnem sistemu.",
        invalid_profile = "Vnesi imena in različne dosege govora.",
        stale_settings = "Nastavitve so se med urejanjem spremenile. Prikazane so najnovejše vrednosti.",
        save_failed = "Strežnik ni mogel shraniti nastavitev."
    }
}
