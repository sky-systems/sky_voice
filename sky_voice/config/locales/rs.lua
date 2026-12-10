VoiceLocales["rs"] = {
    language = "sr-Latn",
    settings_title = "Podešavanja glasa",
    management_title = "Upravljanje glasom",
    chat_suggestions = {
        Settings = { help = "Otvori ili zatvori podešavanja glasa." },
        Admin = { help = "Otvori upravljanje glasom na serveru." },
        Microphone = {
            help = "Postavi ili ukloni privremeni mikrofon.",
            params = {
                { name = "Radnja", help = "Koristi place ili remove." },
                { name = "Profil", help = "Opciono za place. Podrazumevani profil je microphone." }
            }
        },
        Cycle = { help = "Prebaci na sledeći domet glasa." },
        Volume = {
            help = "Podesi jačinu zvuka radija i poziva.",
            params = { { name = "Jačina zvuka", help = "Od 0 do 100 procenata." } }
        },
        Intent = {
            help = "Podesi režim zvuka mikrofona.",
            params = { { name = "Režim", help = "Koristi speech ili music." } }
        },
        Mute = {
            help = "Utišaj igrača ili mu vrati glas.",
            params = {
                { name = "ID na serveru", help = "ID igrača na serveru." },
                { name = "Sekunde", help = "Opciono. Podrazumevana vrednost je 900. Unesi 0 za utišavanje na neodređeno." },
                { name = "Razlog", help = "Opcioni razlog za utišavanje." }
            }
        }
    },
    personal = "Lično",
    administration = "Administracija",
    mode = "Domet glasa",
    distances = "Dometi glasa",
    mode_name = "Naziv",
    add_mode = "Dodaj domet",
    remove_mode = "Ukloni domet",
    distance_unit = "m",
    default_mode = "Podrazumevani režim govora",
    save = "Sačuvaj podešavanja",
    saved = "Podešavanja servera su sačuvana.",
    whisper = "Šapat",
    normal = "Normalno",
    shout = "Vikanje",
    range_hud_custom = "Prilagođeno",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Radio",
    hud_secondary_radio = "Sekundarni radio",
    hud_radio_connected = "Povezan",
    hud_call = "Poziv je u toku",
    teamSpeakDisconnected = "Čeka se Sky Voice dodatak u TeamSpeaku 3.",
    teamSpeakSecondaryVolume = "Jačina zvuka drugog radija",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak nije povezan",
        muted = "Utišano",
        voice_off = "Glasovni čet je isključen",
        mic_off = "Mikrofon je isključen",
        unavailable = "Glas nije dostupan"
    },
    hud = "HUD",
    hud_reset = "Vrati podrazumevano",
    hud_range_enabled = "Domet glasa na HUD-u",
    hud_range_position = "Položaj prikaza dometa glasa",
    hud_mute_enabled = "Obaveštenje o utišavanju",
    hud_mute_position = "Položaj obaveštenja o utišavanju",
    hud_positions = {
        ["top-left"] = "Gore levo",
        ["top-center"] = "Gore u sredini",
        ["top-right"] = "Gore desno",
        ["center-left"] = "Sredina levo",
        ["center"] = "Sredina",
        ["center-right"] = "Sredina desno",
        ["bottom-left"] = "Dole levo",
        ["bottom-center"] = "Dole u sredini",
        ["bottom-right"] = "Dole desno"
    },
    cycle = "Voice · Promeni domet glasa",
    push_to_talk = "Voice · Pritisni za govor preko radija",
    radio_volume = "Jačina zvuka radija",
    call_volume = "Jačina zvuka poziva",
    radio_receive = "Prijem radija",
    primary_radio = "Glavni radio",
    secondary_radio = "Sekundarni radio",
    radio_output = "Izlaz zvuka glavnog radija",
    secondary_radio_output = "Izlaz zvuka sekundarnog radija",
    output_left = "Levo",
    output_center = "Sredina",
    output_right = "Desno",
    close = "Zatvori",
    game_settings = "Podešavanja glasa u FiveM-u",
    voice_enabled = "Glasovni čet",
    mic_enabled = "Mikrofon",
    voice_mode = "Režim glasovnog četa",
    voice_activated = "Aktivacija glasom",
    voice_ptt = "Pritisni za govor",
    voice_volume = "Jačina zvuka glasovnog četa",
    mic_volume = "Jačina zvuka mikrofona",
    mic_sensitivity = "Osetljivost mikrofona",
    echo_cancellation = "Uklanjanje eha",
    mic_normalization = "Normalizacija nivoa mikrofona",
    noise_suppression = "Smanjenje šuma",
    voice_bitrate = "Brzina prenosa",
    enabled = "Uključeno",
    disabled = "Isključeno",
    station = {
        start = "Uključi mikrofon",
        stop = "Isključi mikrofon",
        on = "Mikrofon je uključen",
        off = "Mikrofon je isključen",
        admin = {
            usage = "Koristi /%s place [profil] ili /%s remove.",
            placed = "Privremeni mikrofon je postavljen.",
            removed = "Privremeni mikrofon je uklonjen.",
            already_here = "U blizini već postoji privremeni mikrofon.",
            none_nearby = "Priđi privremenom mikrofonu da bi ga uklonio.",
            position_unavailable = "Tvoj položaj nije dostupan. Pokušaj ponovo kada se tvoj lik pojavi u igri."
        },
        errors = {
            megaphone_station = "Ovaj mikrofon nije dostupan.",
            megaphone_station_range = "Priđi bliže mikrofonu.",
            megaphone_station_busy = "Neko već koristi ovaj mikrofon.",
            megaphone_busy = "Drugi resurs trenutno upravlja pojačanjem tvog glasa."
        }
    },
    mute_hud = {
        title = "Glasovni čet je utišan",
        duration = "Trajanje",
        reason = "Razlog",
        unlimited = "Na neodređeno",
        no_reason = "Razlog nije naveden",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Povezivanje sa glasovnim četom…",
    errors = {
        not_ready = "Povezivanje sa glasovnim četom još traje.",
        voice_conflict = "pma-voice je i dalje aktivan.",
        voice_disabled = "Glasovni čet je isključen na serveru.",
        mumble_enabled = "Da bi koristio Sky Voice, isključi kompatibilnost sa Mumble-om u Enhanced izdanju.",
        artifact_unsupported = "Ova verzija servera nema ugrađene glasovne funkcije izdanja Enhanced.",
        radio_denied = "Nemaš pristup tom kanalu.",
        radio_output_unavailable = "Nije moguće promeniti izlaz zvuka radija.",
        invalid_setting = "Unesi važeću vrednost.",
        capacity = "Glasovni server nije mogao da dodeli kanal.",
        slow_down = "Sačekaj trenutak.",
        timeout = "Server nije potvrdio promenu.",
        admin_denied = "Nemaš dozvolu da menjaš podešavanja servera.",
        range_edit_disabled = "Ovaj server upravlja dometima glasa u datoteci sa podešavanjima.",
        call_authorization_required = "Resurs telefona mora da odobri ovaj poziv na serveru.",
        unsupported_backend = "Ova opcija nije dostupna u ovom glasovnom sistemu.",
        invalid_profile = "Unesi nazive i različite domete glasa.",
        stale_settings = "Podešavanja su se promenila tokom izmene. Prikazane su najnovije vrednosti.",
        save_failed = "Server nije mogao da sačuva podešavanja."
    }
}
