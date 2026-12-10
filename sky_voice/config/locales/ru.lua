VoiceLocales["ru"] = {
    language = "ru",
    settings_title = "Настройки голоса",
    management_title = "Управление голосом",
    chat_suggestions = {
        Settings = { help = "Открывает или закрывает настройки голоса." },
        Admin = { help = "Открывает управление голосом на сервере." },
        Microphone = {
            help = "Устанавливает или убирает временный микрофон.",
            params = {
                { name = "Действие", help = "Используйте place или remove." },
                { name = "Профиль", help = "Необязательно для place. Профиль по умолчанию — microphone." }
            }
        },
        Cycle = { help = "Переключает на следующую дальность голоса." },
        Volume = {
            help = "Настраивает громкость рации и звонков.",
            params = { { name = "Громкость", help = "От 0 до 100 процентов." } }
        },
        Intent = {
            help = "Выбирает режим звука микрофона.",
            params = { { name = "Режим", help = "Используйте speech или music." } }
        },
        Mute = {
            help = "Отключает или возвращает голос игрока.",
            params = {
                { name = "ID на сервере", help = "Идентификатор игрока на сервере." },
                { name = "Секунды", help = "Необязательно. По умолчанию 900. Укажите 0, чтобы отключить голос бессрочно." },
                { name = "Причина", help = "Необязательная причина отключения голоса." }
            }
        }
    },
    personal = "Личные",
    administration = "Администрирование",
    mode = "Дальность голоса",
    distances = "Варианты дальности голоса",
    mode_name = "Название",
    add_mode = "Добавить дальность",
    remove_mode = "Удалить дальность",
    distance_unit = "м",
    default_mode = "Режим голоса по умолчанию",
    save = "Сохранить настройки",
    saved = "Настройки сервера сохранены.",
    whisper = "Шёпот",
    normal = "Обычный",
    shout = "Крик",
    range_hud_custom = "Пользовательская",
    range_hud_megaphone = "Мегафон",
    range_hud_microphone = "Микрофон",
    hud_radio = "Рация",
    hud_secondary_radio = "Дополнительная рация",
    hud_radio_connected = "Подключено",
    hud_call = "Идёт звонок",
    teamSpeakDisconnected = "Ожидание плагина Sky Voice в TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Громкость второй рации",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak отключён",
        muted = "Голос отключён",
        voice_off = "Голосовой чат выключен",
        mic_off = "Микрофон выключен",
        unavailable = "Голос недоступен"
    },
    hud = "HUD",
    hud_reset = "Сбросить",
    hud_range_enabled = "Дальность голоса на HUD",
    hud_range_position = "Положение дальности голоса",
    hud_mute_enabled = "Уведомление об отключении голоса",
    hud_mute_position = "Положение уведомления",
    hud_positions = {
        ["top-left"] = "Сверху слева",
        ["top-center"] = "Сверху по центру",
        ["top-right"] = "Сверху справа",
        ["center-left"] = "Посередине слева",
        ["center"] = "По центру",
        ["center-right"] = "Посередине справа",
        ["bottom-left"] = "Снизу слева",
        ["bottom-center"] = "Снизу по центру",
        ["bottom-right"] = "Снизу справа"
    },
    cycle = "Voice · Сменить дальность голоса",
    push_to_talk = "Voice · Говорить по рации при нажатии",
    radio_volume = "Громкость рации",
    call_volume = "Громкость звонков",
    radio_receive = "Приём рации",
    primary_radio = "Основная рация",
    secondary_radio = "Дополнительная рация",
    radio_output = "Выход звука основной рации",
    secondary_radio_output = "Выход звука дополнительной рации",
    output_left = "Слева",
    output_center = "По центру",
    output_right = "Справа",
    close = "Закрыть",
    game_settings = "Настройки голоса FiveM",
    voice_enabled = "Голосовой чат",
    mic_enabled = "Микрофон",
    voice_mode = "Режим голосового чата",
    voice_activated = "Активация голосом",
    voice_ptt = "Голос по нажатию",
    voice_volume = "Громкость голосового чата",
    mic_volume = "Громкость микрофона",
    mic_sensitivity = "Чувствительность микрофона",
    echo_cancellation = "Подавление эха",
    mic_normalization = "Нормализация уровня микрофона",
    noise_suppression = "Подавление шума",
    voice_bitrate = "Битрейт",
    enabled = "Включено",
    disabled = "Выключено",
    station = {
        start = "Включить микрофон",
        stop = "Выключить микрофон",
        on = "Микрофон включён",
        off = "Микрофон выключен",
        admin = {
            usage = "Используйте /%s place [профиль] или /%s remove.",
            placed = "Временный микрофон установлен.",
            removed = "Временный микрофон убран.",
            already_here = "Рядом уже есть временный микрофон.",
            none_nearby = "Подойдите к временному микрофону, чтобы убрать его.",
            position_unavailable = "Ваше местоположение недоступно. Повторите попытку после появления персонажа."
        },
        errors = {
            megaphone_station = "Этот микрофон недоступен.",
            megaphone_station_range = "Подойдите ближе к микрофону.",
            megaphone_station_busy = "Кто-то уже пользуется этим микрофоном.",
            megaphone_busy = "Вашим усилением голоса сейчас управляет другой ресурс."
        }
    },
    mute_hud = {
        title = "Голосовой чат отключён",
        duration = "Длительность",
        reason = "Причина",
        unlimited = "Бессрочно",
        no_reason = "Причина не указана",
        hour = "ч",
        minute = "мин",
        second = "с"
    },
    connecting = "Подключение к голосовому чату…",
    errors = {
        not_ready = "Подключение к голосовому чату ещё не завершено.",
        voice_conflict = "pma-voice всё ещё работает.",
        voice_disabled = "Голосовой чат на сервере отключён.",
        mumble_enabled = "Для работы Sky Voice отключите совместимость с Mumble в Enhanced.",
        artifact_unsupported = "Эта версия сервера не поддерживает встроенные голосовые функции Enhanced.",
        radio_denied = "У вас нет доступа к этому каналу.",
        radio_output_unavailable = "Не удалось изменить выход звука рации.",
        invalid_setting = "Введите допустимое значение.",
        capacity = "Голосовой сервер не смог выделить канал.",
        slow_down = "Подождите немного.",
        timeout = "Сервер не подтвердил изменение.",
        admin_denied = "У вас нет прав на изменение настроек сервера.",
        range_edit_disabled = "Этот сервер управляет дальностью голоса в файле конфигурации.",
        call_authorization_required = "Телефонный ресурс должен разрешить этот звонок на сервере.",
        unsupported_backend = "Эта настройка недоступна в этой голосовой системе.",
        invalid_profile = "Введите названия и разные значения дальности голоса.",
        stale_settings = "Настройки изменились во время редактирования. Показаны последние значения.",
        save_failed = "Сервер не смог сохранить настройки."
    }
}
