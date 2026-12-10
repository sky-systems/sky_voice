VoiceLocales["fi"] = {
    language = "fi",
    settings_title = "Ääniasetukset",
    management_title = "Puheäänen hallinta",
    chat_suggestions = {
        Settings = { help = "Avaa tai sulje ääniasetukset." },
        Admin = { help = "Avaa palvelimen puheäänen hallinta." },
        Microphone = {
            help = "Aseta tai poista tilapäinen mikrofoni.",
            params = {
                { name = "Toiminto", help = "Käytä place tai remove." },
                { name = "Profiili", help = "Valinnainen place-komennolle. Oletusprofiili on microphone." }
            }
        },
        Cycle = { help = "Vaihda seuraavaan puhe-etäisyyteen." },
        Volume = {
            help = "Säädä radion ja puheluiden äänenvoimakkuutta.",
            params = { { name = "Äänenvoimakkuus", help = "0–100 prosenttia." } }
        },
        Intent = {
            help = "Aseta mikrofonin äänitila.",
            params = { { name = "Tila", help = "Käytä speech tai music." } }
        },
        Mute = {
            help = "Mykistä pelaaja tai poista mykistys.",
            params = {
                { name = "Palvelintunnus", help = "Pelaajan tunnus palvelimella." },
                { name = "Sekunnit", help = "Valinnainen. Oletus on 900. Arvo 0 mykistää toistaiseksi." },
                { name = "Syy", help = "Valinnainen syy mykistykselle." }
            }
        }
    },
    personal = "Omat asetukset",
    administration = "Hallinta",
    mode = "Puhe-etäisyys",
    distances = "Puhe-etäisyydet",
    mode_name = "Nimi",
    add_mode = "Lisää etäisyys",
    remove_mode = "Poista etäisyys",
    distance_unit = "m",
    default_mode = "Oletuspuhetila",
    save = "Tallenna asetukset",
    saved = "Palvelimen asetukset tallennettiin.",
    whisper = "Kuiskaus",
    normal = "Normaali",
    shout = "Huuto",
    range_hud_custom = "Mukautettu",
    range_hud_megaphone = "Megafoni",
    range_hud_microphone = "Mikrofoni",
    hud_radio = "Radio",
    hud_secondary_radio = "Toissijainen radio",
    hud_radio_connected = "Yhdistetty",
    hud_call = "Puhelu käynnissä",
    teamSpeakDisconnected = "Odotetaan Sky Voice -lisäosaa TeamSpeak 3:ssa.",
    teamSpeakSecondaryVolume = "Toissijaisen radion äänenvoimakkuus",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak-yhteys katkennut",
        muted = "Mykistetty",
        voice_off = "Äänikeskustelu pois käytöstä",
        mic_off = "Mikrofoni pois käytöstä",
        unavailable = "Puheääni ei ole käytettävissä"
    },
    hud = "HUD",
    hud_reset = "Palauta oletukset",
    hud_range_enabled = "Puhe-etäisyys HUDissa",
    hud_range_position = "Puhe-etäisyyden sijainti",
    hud_mute_enabled = "Mykistysilmoitus",
    hud_mute_position = "Mykistysilmoituksen sijainti",
    hud_positions = {
        ["top-left"] = "Ylhäällä vasemmalla",
        ["top-center"] = "Ylhäällä keskellä",
        ["top-right"] = "Ylhäällä oikealla",
        ["center-left"] = "Keskellä vasemmalla",
        ["center"] = "Keskellä",
        ["center-right"] = "Keskellä oikealla",
        ["bottom-left"] = "Alhaalla vasemmalla",
        ["bottom-center"] = "Alhaalla keskellä",
        ["bottom-right"] = "Alhaalla oikealla"
    },
    cycle = "Voice · Vaihda puhe-etäisyyttä",
    push_to_talk = "Voice · Paina puhuaksesi radioon",
    radio_volume = "Radion äänenvoimakkuus",
    call_volume = "Puhelujen äänenvoimakkuus",
    radio_receive = "Radion vastaanotto",
    primary_radio = "Ensisijainen radio",
    secondary_radio = "Toissijainen radio",
    radio_output = "Ensisijaisen radion äänilähtö",
    secondary_radio_output = "Toissijaisen radion äänilähtö",
    output_left = "Vasen",
    output_center = "Keskellä",
    output_right = "Oikea",
    close = "Sulje",
    game_settings = "FiveM:n ääniasetukset",
    voice_enabled = "Äänikeskustelu",
    mic_enabled = "Mikrofoni",
    voice_mode = "Äänikeskustelun tila",
    voice_activated = "Ääniaktivointi",
    voice_ptt = "Paina puhuaksesi",
    voice_volume = "Äänikeskustelun äänenvoimakkuus",
    mic_volume = "Mikrofonin äänenvoimakkuus",
    mic_sensitivity = "Mikrofonin herkkyys",
    echo_cancellation = "Kaiunpoisto",
    mic_normalization = "Mikrofonitason normalisointi",
    noise_suppression = "Kohinanvaimennus",
    voice_bitrate = "Bittinopeus",
    enabled = "Päällä",
    disabled = "Pois",
    station = {
        start = "Kytke mikrofoni päälle",
        stop = "Kytke mikrofoni pois päältä",
        on = "Mikrofoni päällä",
        off = "Mikrofoni pois päältä",
        admin = {
            usage = "Käytä /%s place [profiili] tai /%s remove.",
            placed = "Tilapäinen mikrofoni asetettiin.",
            removed = "Tilapäinen mikrofoni poistettiin.",
            already_here = "Lähellä on jo tilapäinen mikrofoni.",
            none_nearby = "Mene tilapäisen mikrofonin viereen, jotta voit poistaa sen.",
            position_unavailable = "Sijaintisi ei ole tiedossa. Yritä uudelleen, kun hahmosi on pelissä."
        },
        errors = {
            megaphone_station = "Tämä mikrofoni ei ole käytettävissä.",
            megaphone_station_range = "Siirry lähemmäs mikrofonia.",
            megaphone_station_busy = "Mikrofoni on jo jonkun käytössä.",
            megaphone_busy = "Toinen resurssi ohjaa tällä hetkellä puheäänesi vahvistusta."
        }
    },
    mute_hud = {
        title = "Äänikeskustelu mykistetty",
        duration = "Kesto",
        reason = "Syy",
        unlimited = "Toistaiseksi",
        no_reason = "Syytä ei ilmoitettu",
        hour = "t",
        minute = "min",
        second = "s"
    },
    connecting = "Yhdistetään äänikeskusteluun…",
    errors = {
        not_ready = "Yhteys äänikeskusteluun muodostetaan vielä.",
        voice_conflict = "pma-voice on edelleen käytössä.",
        voice_disabled = "Palvelimen äänikeskustelu on poistettu käytöstä.",
        mumble_enabled = "Poista Mumble-yhteensopivuus käytöstä Enhancedissa, jotta voit käyttää Sky Voicea.",
        artifact_unsupported = "Tässä palvelinversiossa ei ole Enhancedin omia äänitoimintoja.",
        radio_denied = "Sinulla ei ole pääsyä kyseiselle kanavalle.",
        radio_output_unavailable = "Radion äänilähtöä ei voitu muuttaa.",
        invalid_setting = "Anna kelvollinen arvo.",
        capacity = "Äänipalvelin ei saanut varattua kanavaa.",
        slow_down = "Odota hetki.",
        timeout = "Palvelin ei vahvistanut muutosta.",
        admin_denied = "Sinulla ei ole oikeutta muuttaa palvelimen asetuksia.",
        range_edit_disabled = "Tämä palvelin hallitsee puhe-etäisyyksiä asetustiedostossa.",
        call_authorization_required = "Puhelinresurssin on hyväksyttävä tämä puhelu palvelimella.",
        unsupported_backend = "Tämä toiminto ei ole käytettävissä tässä äänijärjestelmässä.",
        invalid_profile = "Anna nimet ja toisistaan poikkeavat puhe-etäisyydet.",
        stale_settings = "Asetukset muuttuivat muokkauksen aikana. Näytetään uusimmat arvot.",
        save_failed = "Palvelin ei voinut tallentaa asetuksia."
    }
}
