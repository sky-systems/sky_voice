VoiceLocales["it"] = {
    language = "it",
    settings_title = "Impostazioni vocali",
    management_title = "Gestione vocale",
    chat_suggestions = {
        Settings = { help = "Apre o chiude le impostazioni vocali." },
        Admin = { help = "Apre la gestione vocale del server." },
        Microphone = {
            help = "Posiziona o rimuove un microfono temporaneo.",
            params = {
                { name = "Azione", help = "Usa place o remove." },
                { name = "Profilo", help = "Facoltativo con place. Il profilo predefinito è microphone." }
            }
        },
        Cycle = { help = "Passa alla portata vocale successiva." },
        Volume = {
            help = "Regola il volume della radio e delle chiamate.",
            params = { { name = "Volume", help = "Da 0 a 100 percento." } }
        },
        Intent = {
            help = "Imposta la modalità audio del microfono.",
            params = { { name = "Modalità", help = "Usa speech o music." } }
        },
        Mute = {
            help = "Silenzia o riattiva la voce di un giocatore.",
            params = {
                { name = "ID server", help = "ID del giocatore sul server." },
                { name = "Secondi", help = "Facoltativo. Il valore predefinito è 900. Usa 0 per silenziare a tempo indeterminato." },
                { name = "Motivo", help = "Motivo facoltativo del silenziamento." }
            }
        }
    },
    personal = "Personale",
    administration = "Amministrazione",
    mode = "Portata vocale",
    distances = "Portate vocali",
    mode_name = "Nome",
    add_mode = "Aggiungi portata",
    remove_mode = "Rimuovi portata",
    distance_unit = "m",
    default_mode = "Modalità vocale predefinita",
    save = "Salva impostazioni",
    saved = "Impostazioni del server salvate.",
    whisper = "Sussurro",
    normal = "Normale",
    shout = "Urlo",
    range_hud_custom = "Personalizzata",
    range_hud_megaphone = "Megafono",
    range_hud_microphone = "Microfono",
    hud_radio = "Radio",
    hud_secondary_radio = "Radio secondaria",
    hud_radio_connected = "Collegata",
    hud_call = "Chiamata in corso",
    teamSpeakDisconnected = "In attesa del plugin Sky Voice in TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volume della radio secondaria",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak disconnesso",
        muted = "Silenziato",
        voice_off = "Chat vocale disattivata",
        mic_off = "Microfono disattivato",
        unavailable = "Voce non disponibile"
    },
    hud = "HUD",
    hud_reset = "Ripristina",
    hud_range_enabled = "HUD della portata vocale",
    hud_range_position = "Posizione della portata vocale",
    hud_mute_enabled = "Avviso di silenziamento",
    hud_mute_position = "Posizione dell’avviso di silenziamento",
    hud_positions = {
        ["top-left"] = "In alto a sinistra",
        ["top-center"] = "In alto al centro",
        ["top-right"] = "In alto a destra",
        ["center-left"] = "Al centro a sinistra",
        ["center"] = "Centro",
        ["center-right"] = "Al centro a destra",
        ["bottom-left"] = "In basso a sinistra",
        ["bottom-center"] = "In basso al centro",
        ["bottom-right"] = "In basso a destra"
    },
    cycle = "Voice · Cambia portata vocale",
    push_to_talk = "Voice · Premi per parlare alla radio",
    radio_volume = "Volume radio",
    call_volume = "Volume chiamate",
    radio_receive = "Ricezione radio",
    primary_radio = "Radio principale",
    secondary_radio = "Radio secondaria",
    radio_output = "Uscita radio principale",
    secondary_radio_output = "Uscita radio secondaria",
    output_left = "Sinistra",
    output_center = "Centro",
    output_right = "Destra",
    close = "Chiudi",
    game_settings = "Impostazioni vocali di FiveM",
    voice_enabled = "Chat vocale",
    mic_enabled = "Microfono",
    voice_mode = "Modalità della chat vocale",
    voice_activated = "Attivata dalla voce",
    voice_ptt = "Premi per parlare",
    voice_volume = "Volume della chat vocale",
    mic_volume = "Volume del microfono",
    mic_sensitivity = "Sensibilità del microfono",
    echo_cancellation = "Cancellazione dell’eco",
    mic_normalization = "Normalizzazione del livello del microfono",
    noise_suppression = "Riduzione del rumore",
    voice_bitrate = "Bitrate",
    enabled = "Attivo",
    disabled = "Disattivato",
    station = {
        start = "Attiva il microfono",
        stop = "Disattiva il microfono",
        on = "Microfono attivo",
        off = "Microfono disattivato",
        admin = {
            usage = "Usa /%s place [profilo] oppure /%s remove.",
            placed = "Microfono temporaneo posizionato.",
            removed = "Microfono temporaneo rimosso.",
            already_here = "C’è già un microfono temporaneo nelle vicinanze.",
            none_nearby = "Avvicinati al microfono temporaneo per rimuoverlo.",
            position_unavailable = "La tua posizione non è disponibile. Riprova dopo essere entrato in gioco."
        },
        errors = {
            megaphone_station = "Questo microfono non è disponibile.",
            megaphone_station_range = "Avvicinati al microfono.",
            megaphone_station_busy = "Qualcuno sta già usando questo microfono.",
            megaphone_busy = "Un’altra risorsa gestisce attualmente l’amplificazione della tua voce."
        }
    },
    mute_hud = {
        title = "Chat vocale silenziata",
        duration = "Durata",
        reason = "Motivo",
        unlimited = "A tempo indeterminato",
        no_reason = "Nessun motivo indicato",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Connessione alla chat vocale…",
    errors = {
        not_ready = "La chat vocale è ancora in fase di connessione.",
        voice_conflict = "pma-voice è ancora attivo.",
        voice_disabled = "La chat vocale del server è disattivata.",
        mumble_enabled = "Disattiva la compatibilità Mumble su Enhanced per usare Sky Voice.",
        artifact_unsupported = "Questa versione del server non include le funzioni vocali native di Enhanced.",
        radio_denied = "Non hai accesso a quel canale.",
        radio_output_unavailable = "Impossibile cambiare l’uscita radio.",
        invalid_setting = "Inserisci un valore valido.",
        capacity = "Il server vocale non ha potuto assegnare un canale.",
        slow_down = "Attendi un momento.",
        timeout = "Il server non ha confermato la modifica.",
        admin_denied = "Non hai il permesso di modificare le impostazioni del server.",
        range_edit_disabled = "Questo server gestisce le portate vocali nel file di configurazione.",
        call_authorization_required = "La risorsa telefonica deve autorizzare la chiamata sul server.",
        unsupported_backend = "Questa opzione non è disponibile con questo sistema vocale.",
        invalid_profile = "Inserisci nomi e portate vocali distinte.",
        stale_settings = "Le impostazioni sono cambiate durante la modifica. Sono mostrati i valori più recenti.",
        save_failed = "Il server non ha potuto salvare le impostazioni."
    }
}
