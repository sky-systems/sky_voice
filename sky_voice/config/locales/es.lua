VoiceLocales["es"] = {
    language = "es",
    settings_title = "Ajustes de voz",
    management_title = "Administración de voz",
    chat_suggestions = {
        Settings = { help = "Abre o cierra los ajustes de voz." },
        Admin = { help = "Abre la administración de voz del servidor." },
        Microphone = {
            help = "Coloca o retira un micrófono temporal.",
            params = {
                { name = "Acción", help = "Usa place o remove." },
                { name = "Perfil", help = "Opcional con place. El perfil predeterminado es microphone." }
            }
        },
        Cycle = { help = "Cambia al siguiente alcance de voz." },
        Volume = {
            help = "Ajusta el volumen de la radio y las llamadas.",
            params = { { name = "Volumen", help = "De 0 a 100 por ciento." } }
        },
        Intent = {
            help = "Ajusta el modo de audio del micrófono.",
            params = { { name = "Modo", help = "Usa speech o music." } }
        },
        Mute = {
            help = "Silencia o reactiva la voz de un jugador.",
            params = {
                { name = "ID del servidor", help = "ID del jugador en el servidor." },
                { name = "Segundos", help = "Opcional. Por defecto son 900. Usa 0 para un silencio indefinido." },
                { name = "Motivo", help = "Motivo opcional del silencio." }
            }
        }
    },
    personal = "Personal",
    administration = "Administración",
    mode = "Alcance de voz",
    distances = "Alcances de voz",
    mode_name = "Nombre",
    add_mode = "Añadir alcance",
    remove_mode = "Eliminar alcance",
    distance_unit = "m",
    default_mode = "Modo de voz predeterminado",
    save = "Guardar ajustes",
    saved = "Ajustes del servidor guardados.",
    whisper = "Susurro",
    normal = "Normal",
    shout = "Grito",
    range_hud_custom = "Personalizado",
    range_hud_megaphone = "Megáfono",
    range_hud_microphone = "Micrófono",
    hud_radio = "Radio",
    hud_secondary_radio = "Radio secundaria",
    hud_radio_connected = "Conectada",
    hud_call = "Llamada activa",
    teamSpeakDisconnected = "Esperando el complemento Sky Voice en TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volumen de la radio secundaria",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak desconectado",
        muted = "Silenciado",
        voice_off = "Chat de voz desactivado",
        mic_off = "Micrófono desactivado",
        unavailable = "Voz no disponible"
    },
    hud = "HUD",
    hud_reset = "Restablecer",
    hud_range_enabled = "HUD del alcance de voz",
    hud_range_position = "Posición del alcance de voz",
    hud_mute_enabled = "Aviso de silencio",
    hud_mute_position = "Posición del aviso de silencio",
    hud_positions = {
        ["top-left"] = "Arriba a la izquierda",
        ["top-center"] = "Arriba al centro",
        ["top-right"] = "Arriba a la derecha",
        ["center-left"] = "Centro a la izquierda",
        ["center"] = "Centro",
        ["center-right"] = "Centro a la derecha",
        ["bottom-left"] = "Abajo a la izquierda",
        ["bottom-center"] = "Abajo al centro",
        ["bottom-right"] = "Abajo a la derecha"
    },
    cycle = "Voice · Cambiar el alcance de voz",
    push_to_talk = "Voice · Pulsar para hablar por radio",
    radio_volume = "Volumen de la radio",
    call_volume = "Volumen de las llamadas",
    radio_receive = "Recepción de radio",
    primary_radio = "Radio principal",
    secondary_radio = "Radio secundaria",
    radio_output = "Salida de la radio principal",
    secondary_radio_output = "Salida de la radio secundaria",
    output_left = "Izquierda",
    output_center = "Centro",
    output_right = "Derecha",
    close = "Cerrar",
    game_settings = "Ajustes de voz de FiveM",
    voice_enabled = "Chat de voz",
    mic_enabled = "Micrófono",
    voice_mode = "Modo del chat de voz",
    voice_activated = "Activado por voz",
    voice_ptt = "Pulsar para hablar",
    voice_volume = "Volumen del chat de voz",
    mic_volume = "Volumen del micrófono",
    mic_sensitivity = "Sensibilidad del micrófono",
    echo_cancellation = "Cancelación de eco",
    mic_normalization = "Normalización del nivel del micrófono",
    noise_suppression = "Supresión de ruido",
    voice_bitrate = "Tasa de bits",
    enabled = "Activado",
    disabled = "Desactivado",
    station = {
        start = "Encender micrófono",
        stop = "Apagar micrófono",
        on = "Micrófono encendido",
        off = "Micrófono apagado",
        admin = {
            usage = "Usa /%s place [perfil] o /%s remove.",
            placed = "Micrófono temporal colocado.",
            removed = "Micrófono temporal retirado.",
            already_here = "Ya hay un micrófono temporal cerca.",
            none_nearby = "Acércate al micrófono temporal para retirarlo.",
            position_unavailable = "Tu posición aún no está disponible. Inténtalo cuando hayas aparecido en el juego."
        },
        errors = {
            megaphone_station = "Este micrófono no está disponible.",
            megaphone_station_range = "Acércate al micrófono.",
            megaphone_station_busy = "Alguien ya está usando este micrófono.",
            megaphone_busy = "Otro recurso controla la amplificación de tu voz."
        }
    },
    mute_hud = {
        title = "Chat de voz silenciado",
        duration = "Duración",
        reason = "Motivo",
        unlimited = "Indefinido",
        no_reason = "Sin motivo indicado",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Conectando al chat de voz…",
    errors = {
        not_ready = "El chat de voz aún se está conectando.",
        voice_conflict = "pma-voice sigue activo.",
        voice_disabled = "El chat de voz del servidor está desactivado.",
        mumble_enabled = "Desactiva la compatibilidad con Mumble en Enhanced para usar Sky Voice.",
        artifact_unsupported = "Esta versión del servidor no incluye las funciones nativas de voz de Enhanced.",
        radio_denied = "No tienes acceso a ese canal.",
        radio_output_unavailable = "No se pudo cambiar la salida de radio.",
        invalid_setting = "Introduce un valor válido.",
        capacity = "El servidor de voz no pudo asignar un canal.",
        slow_down = "Espera un momento.",
        timeout = "El servidor no confirmó el cambio.",
        admin_denied = "No tienes permiso para cambiar los ajustes del servidor.",
        range_edit_disabled = "Este servidor gestiona los alcances de voz en su archivo de configuración.",
        call_authorization_required = "El recurso de telefonía debe autorizar esta llamada en el servidor.",
        unsupported_backend = "Esta opción no está disponible con este sistema de voz.",
        invalid_profile = "Introduce nombres y alcances de voz distintos.",
        stale_settings = "Los ajustes cambiaron mientras editabas. Se muestran los valores más recientes.",
        save_failed = "El servidor no pudo guardar los ajustes."
    }
}
