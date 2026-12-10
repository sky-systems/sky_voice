VoiceLocales["pt"] = {
    language = "pt-PT",
    settings_title = "Definições de voz",
    management_title = "Gestão de voz",
    chat_suggestions = {
        Settings = { help = "Abre ou fecha as definições de voz." },
        Admin = { help = "Abre a gestão de voz do servidor." },
        Microphone = {
            help = "Coloca ou remove um microfone temporário.",
            params = {
                { name = "Ação", help = "Usa place ou remove." },
                { name = "Perfil", help = "Opcional com place. O perfil predefinido é microphone." }
            }
        },
        Cycle = { help = "Muda para o alcance de voz seguinte." },
        Volume = {
            help = "Ajusta o volume do rádio e das chamadas.",
            params = { { name = "Volume", help = "De 0 a 100 por cento." } }
        },
        Intent = {
            help = "Define o modo de áudio do microfone.",
            params = { { name = "Modo", help = "Usa speech ou music." } }
        },
        Mute = {
            help = "Silencia um jogador ou repõe a sua voz.",
            params = {
                { name = "ID do servidor", help = "ID do jogador no servidor." },
                { name = "Segundos", help = "Opcional. A duração predefinida é 900. Usa 0 para silenciar por tempo indeterminado." },
                { name = "Motivo", help = "Motivo opcional do silenciamento." }
            }
        }
    },
    personal = "Pessoal",
    administration = "Administração",
    mode = "Alcance de voz",
    distances = "Alcances de voz",
    mode_name = "Nome",
    add_mode = "Adicionar alcance",
    remove_mode = "Remover alcance",
    distance_unit = "m",
    default_mode = "Modo de voz predefinido",
    save = "Guardar definições",
    saved = "Definições do servidor guardadas.",
    whisper = "Sussurro",
    normal = "Normal",
    shout = "Grito",
    range_hud_custom = "Personalizado",
    range_hud_megaphone = "Megafone",
    range_hud_microphone = "Microfone",
    hud_radio = "Rádio",
    hud_secondary_radio = "Rádio secundário",
    hud_radio_connected = "Ligado",
    hud_call = "Chamada ativa",
    teamSpeakDisconnected = "À espera do plugin Sky Voice no TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volume do rádio secundário",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak desligado",
        muted = "Silenciado",
        voice_off = "Chat de voz desligado",
        mic_off = "Microfone desligado",
        unavailable = "Voz indisponível"
    },
    hud = "HUD",
    hud_reset = "Repor",
    hud_range_enabled = "HUD do alcance de voz",
    hud_range_position = "Posição do alcance de voz",
    hud_mute_enabled = "Aviso de silenciamento",
    hud_mute_position = "Posição do aviso de silenciamento",
    hud_positions = {
        ["top-left"] = "Canto superior esquerdo",
        ["top-center"] = "Centro superior",
        ["top-right"] = "Canto superior direito",
        ["center-left"] = "Centro esquerdo",
        ["center"] = "Centro",
        ["center-right"] = "Centro direito",
        ["bottom-left"] = "Canto inferior esquerdo",
        ["bottom-center"] = "Centro inferior",
        ["bottom-right"] = "Canto inferior direito"
    },
    cycle = "Voice · Mudar o alcance de voz",
    push_to_talk = "Voice · Premir para falar no rádio",
    radio_volume = "Volume do rádio",
    call_volume = "Volume das chamadas",
    radio_receive = "Receção de rádio",
    primary_radio = "Rádio principal",
    secondary_radio = "Rádio secundário",
    radio_output = "Saída do rádio principal",
    secondary_radio_output = "Saída do rádio secundário",
    output_left = "Esquerda",
    output_center = "Centro",
    output_right = "Direita",
    close = "Fechar",
    game_settings = "Definições de voz do FiveM",
    voice_enabled = "Chat de voz",
    mic_enabled = "Microfone",
    voice_mode = "Modo do chat de voz",
    voice_activated = "Ativado por voz",
    voice_ptt = "Premir para falar",
    voice_volume = "Volume do chat de voz",
    mic_volume = "Volume do microfone",
    mic_sensitivity = "Sensibilidade do microfone",
    echo_cancellation = "Cancelamento de eco",
    mic_normalization = "Normalização do nível do microfone",
    noise_suppression = "Supressão de ruído",
    voice_bitrate = "Taxa de bits",
    enabled = "Ligado",
    disabled = "Desligado",
    station = {
        start = "Ligar o microfone",
        stop = "Desligar o microfone",
        on = "Microfone ligado",
        off = "Microfone desligado",
        admin = {
            usage = "Usa /%s place [perfil] ou /%s remove.",
            placed = "Microfone temporário colocado.",
            removed = "Microfone temporário removido.",
            already_here = "Já existe um microfone temporário nas proximidades.",
            none_nearby = "Aproxima-te do microfone temporário para o remover.",
            position_unavailable = "A tua posição está indisponível. Tenta novamente depois de entrares no jogo."
        },
        errors = {
            megaphone_station = "Este microfone está indisponível.",
            megaphone_station_range = "Aproxima-te do microfone.",
            megaphone_station_busy = "Alguém já está a usar este microfone.",
            megaphone_busy = "Outro recurso controla atualmente a amplificação da tua voz."
        }
    },
    mute_hud = {
        title = "Chat de voz silenciado",
        duration = "Duração",
        reason = "Motivo",
        unlimited = "Por tempo indeterminado",
        no_reason = "Sem motivo indicado",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "A ligar ao chat de voz…",
    errors = {
        not_ready = "A ligação ao chat de voz ainda está em curso.",
        voice_conflict = "O pma-voice ainda está ativo.",
        voice_disabled = "O chat de voz do servidor está desativado.",
        mumble_enabled = "Desativa a compatibilidade com Mumble no Enhanced para usar o Sky Voice.",
        artifact_unsupported = "Esta versão do servidor não inclui as funções nativas de voz do Enhanced.",
        radio_denied = "Não tens acesso a esse canal.",
        radio_output_unavailable = "Não foi possível alterar a saída do rádio.",
        invalid_setting = "Introduz um valor válido.",
        capacity = "O servidor de voz não conseguiu atribuir um canal.",
        slow_down = "Aguarda um momento.",
        timeout = "O servidor não confirmou a alteração.",
        admin_denied = "Não tens permissão para alterar as definições do servidor.",
        range_edit_disabled = "Este servidor gere os alcances de voz no ficheiro de configuração.",
        call_authorization_required = "O recurso de telefone tem de autorizar esta chamada no servidor.",
        unsupported_backend = "Esta opção não está disponível neste sistema de voz.",
        invalid_profile = "Introduz nomes e alcances de voz distintos.",
        stale_settings = "As definições mudaram durante a edição. São apresentados os valores mais recentes.",
        save_failed = "O servidor não conseguiu guardar as definições."
    }
}
