VoiceLocales["hu"] = {
    language = "hu",
    settings_title = "Hangbeállítások",
    management_title = "Hangkezelés",
    chat_suggestions = {
        Settings = { help = "Megnyitja vagy bezárja a hangbeállításokat." },
        Admin = { help = "Megnyitja a szerver hangkezelőjét." },
        Microphone = {
            help = "Elhelyez vagy eltávolít egy ideiglenes mikrofont.",
            params = {
                { name = "Művelet", help = "Használd a place vagy a remove műveletet." },
                { name = "Profil", help = "A place műveletnél opcionális. Az alapértelmezett profil a microphone." }
            }
        },
        Cycle = { help = "A következő beszédtávolságra vált." },
        Volume = {
            help = "Beállítja a rádió és a hívások hangerejét.",
            params = { { name = "Hangerő", help = "0 és 100 százalék között." } }
        },
        Intent = {
            help = "Beállítja a mikrofon hangmódját.",
            params = { { name = "Mód", help = "Használd a speech vagy a music módot." } }
        },
        Mute = {
            help = "Némít vagy felold egy játékost.",
            params = {
                { name = "Szerverazonosító", help = "A játékos azonosítója a szerveren." },
                { name = "Másodperc", help = "Opcionális. Alapértelmezés szerint 900. A 0 határozatlan idejű némítást jelent." },
                { name = "Indok", help = "A némítás opcionális indoka." }
            }
        }
    },
    personal = "Személyes",
    administration = "Adminisztráció",
    mode = "Beszédtávolság",
    distances = "Beszédtávolságok",
    mode_name = "Név",
    add_mode = "Távolság hozzáadása",
    remove_mode = "Távolság eltávolítása",
    distance_unit = "m",
    default_mode = "Alapértelmezett beszédmód",
    save = "Beállítások mentése",
    saved = "A szerverbeállítások mentve.",
    whisper = "Suttogás",
    normal = "Normál",
    shout = "Kiáltás",
    range_hud_custom = "Egyéni",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Rádió",
    hud_secondary_radio = "Másodlagos rádió",
    hud_radio_connected = "Csatlakoztatva",
    hud_call = "Folyamatban lévő hívás",
    teamSpeakDisconnected = "Várakozás a Sky Voice bővítményre a TeamSpeak 3-ban.",
    teamSpeakSecondaryVolume = "Másodlagos rádió hangereje",
    hud_voice = {
        teamspeak_disconnected = "A TeamSpeak kapcsolata megszakadt",
        muted = "Némítva",
        voice_off = "Hangcsevegés kikapcsolva",
        mic_off = "Mikrofon kikapcsolva",
        unavailable = "Hang nem elérhető"
    },
    hud = "HUD",
    hud_reset = "Visszaállítás",
    hud_range_enabled = "Beszédtávolság kijelzése",
    hud_range_position = "A beszédtávolság kijelzésének helye",
    hud_mute_enabled = "Némítási értesítés",
    hud_mute_position = "A némítási értesítés helye",
    hud_positions = {
        ["top-left"] = "Bal felső",
        ["top-center"] = "Felül középen",
        ["top-right"] = "Jobb felső",
        ["center-left"] = "Balra középen",
        ["center"] = "Középen",
        ["center-right"] = "Jobbra középen",
        ["bottom-left"] = "Bal alsó",
        ["bottom-center"] = "Alul középen",
        ["bottom-right"] = "Jobb alsó"
    },
    cycle = "Voice · Beszédtávolság váltása",
    push_to_talk = "Voice · Rádiózás gombnyomással",
    radio_volume = "Rádió hangereje",
    call_volume = "Hívások hangereje",
    radio_receive = "Rádióvétel",
    primary_radio = "Elsődleges rádió",
    secondary_radio = "Másodlagos rádió",
    radio_output = "Elsődleges rádió hangkimenete",
    secondary_radio_output = "Másodlagos rádió hangkimenete",
    output_left = "Bal",
    output_center = "Közép",
    output_right = "Jobb",
    close = "Bezárás",
    game_settings = "FiveM hangbeállítások",
    voice_enabled = "Hangcsevegés",
    mic_enabled = "Mikrofon",
    voice_mode = "Hangcsevegési mód",
    voice_activated = "Hangaktiválás",
    voice_ptt = "Nyomd meg a beszédhez",
    voice_volume = "Hangcsevegés hangereje",
    mic_volume = "Mikrofon hangereje",
    mic_sensitivity = "Mikrofon érzékenysége",
    echo_cancellation = "Visszhangszűrés",
    mic_normalization = "Mikrofonszint normalizálása",
    noise_suppression = "Zajszűrés",
    voice_bitrate = "Bitráta",
    enabled = "Be",
    disabled = "Ki",
    station = {
        start = "Mikrofon bekapcsolása",
        stop = "Mikrofon kikapcsolása",
        on = "Mikrofon bekapcsolva",
        off = "Mikrofon kikapcsolva",
        admin = {
            usage = "Használd a /%s place [profil] vagy a /%s remove parancsot.",
            placed = "Ideiglenes mikrofon elhelyezve.",
            removed = "Ideiglenes mikrofon eltávolítva.",
            already_here = "Már van ideiglenes mikrofon a közelben.",
            none_nearby = "Állj az ideiglenes mikrofon mellé az eltávolításhoz.",
            position_unavailable = "A pozíciód nem érhető el. Próbáld újra, miután megjelent a karaktered."
        },
        errors = {
            megaphone_station = "Ez a mikrofon nem érhető el.",
            megaphone_station_range = "Menj közelebb a mikrofonhoz.",
            megaphone_station_busy = "Ezt a mikrofont már használja valaki.",
            megaphone_busy = "Jelenleg másik erőforrás vezérli a hangerősítésedet."
        }
    },
    mute_hud = {
        title = "Hangcsevegés némítva",
        duration = "Időtartam",
        reason = "Indok",
        unlimited = "Határozatlan",
        no_reason = "Nincs megadott indok",
        hour = "ó",
        minute = "p",
        second = "mp"
    },
    connecting = "Csatlakozás a hangcsevegéshez…",
    errors = {
        not_ready = "A hangcsevegés még csatlakozik.",
        voice_conflict = "A pma-voice továbbra is aktív.",
        voice_disabled = "A szerveren ki van kapcsolva a hangcsevegés.",
        mumble_enabled = "A Sky Voice használatához kapcsold ki a Mumble-kompatibilitást az Enhanced kiadásban.",
        artifact_unsupported = "A szerver ezen verziója nem tartalmazza az Enhanced natív hangfunkcióit.",
        radio_denied = "Nincs hozzáférésed ehhez a csatornához.",
        radio_output_unavailable = "A rádió hangkimenetét nem sikerült módosítani.",
        invalid_setting = "Adj meg érvényes értéket.",
        capacity = "A hangkiszolgáló nem tudott csatornát lefoglalni.",
        slow_down = "Várj egy pillanatot.",
        timeout = "A szerver nem erősítette meg a módosítást.",
        admin_denied = "Nincs jogosultságod a szerverbeállítások módosításához.",
        range_edit_disabled = "Ez a szerver a konfigurációs fájlban kezeli a beszédtávolságokat.",
        call_authorization_required = "A telefon erőforrásának a szerveren kell engedélyeznie a hívást.",
        unsupported_backend = "Ez a beállítás nem érhető el ebben a hangrendszerben.",
        invalid_profile = "Adj meg neveket és különböző beszédtávolságokat.",
        stale_settings = "Szerkesztés közben megváltoztak a beállítások. A legújabb értékek láthatók.",
        save_failed = "A szerver nem tudta menteni a beállításokat."
    }
}
