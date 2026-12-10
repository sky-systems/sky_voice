VoiceLocales["pl"] = {
    language = "pl",
    settings_title = "Ustawienia głosu",
    management_title = "Zarządzanie głosem",
    chat_suggestions = {
        Settings = { help = "Otwiera lub zamyka ustawienia głosu." },
        Admin = { help = "Otwiera panel zarządzania głosem na serwerze." },
        Microphone = {
            help = "Ustawia lub usuwa tymczasowy mikrofon.",
            params = {
                { name = "Akcja", help = "Użyj place lub remove." },
                { name = "Profil", help = "Opcjonalny przy place. Domyślny profil to microphone." }
            }
        },
        Cycle = { help = "Przełącza na kolejny zasięg głosu." },
        Volume = {
            help = "Ustawia głośność radia i rozmów.",
            params = { { name = "Głośność", help = "Od 0 do 100 procent." } }
        },
        Intent = {
            help = "Ustawia tryb dźwięku mikrofonu.",
            params = { { name = "Tryb", help = "Użyj speech lub music." } }
        },
        Mute = {
            help = "Wycisza gracza lub cofa jego wyciszenie.",
            params = {
                { name = "ID serwera", help = "ID gracza na serwerze." },
                { name = "Sekundy", help = "Opcjonalne. Domyślnie 900. Użyj 0, by wyciszyć bezterminowo." },
                { name = "Powód", help = "Opcjonalny powód wyciszenia." }
            }
        }
    },
    personal = "Osobiste",
    administration = "Administracja",
    mode = "Zasięg głosu",
    distances = "Zasięgi głosu",
    mode_name = "Nazwa",
    add_mode = "Dodaj zasięg",
    remove_mode = "Usuń zasięg",
    distance_unit = "m",
    default_mode = "Domyślny tryb głosu",
    save = "Zapisz ustawienia",
    saved = "Ustawienia serwera zapisane.",
    whisper = "Szept",
    normal = "Normalny",
    shout = "Krzyk",
    range_hud_custom = "Własny",
    range_hud_megaphone = "Megafon",
    range_hud_microphone = "Mikrofon",
    hud_radio = "Radio",
    hud_secondary_radio = "Radio dodatkowe",
    hud_radio_connected = "Połączono",
    hud_call = "Trwa rozmowa",
    teamSpeakDisconnected = "Oczekiwanie na wtyczkę Sky Voice w TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Głośność radia dodatkowego",
    hud_voice = {
        teamspeak_disconnected = "Rozłączono TeamSpeak",
        muted = "Wyciszono",
        voice_off = "Czat głosowy wyłączony",
        mic_off = "Mikrofon wyłączony",
        unavailable = "Głos niedostępny"
    },
    hud = "HUD",
    hud_reset = "Przywróć domyślne",
    hud_range_enabled = "Zasięg głosu na HUD-zie",
    hud_range_position = "Pozycja zasięgu głosu",
    hud_mute_enabled = "Powiadomienie o wyciszeniu",
    hud_mute_position = "Pozycja powiadomienia o wyciszeniu",
    hud_positions = {
        ["top-left"] = "Lewy górny róg",
        ["top-center"] = "Góra na środku",
        ["top-right"] = "Prawy górny róg",
        ["center-left"] = "Środek po lewej",
        ["center"] = "Środek",
        ["center-right"] = "Środek po prawej",
        ["bottom-left"] = "Lewy dolny róg",
        ["bottom-center"] = "Dół na środku",
        ["bottom-right"] = "Prawy dolny róg"
    },
    cycle = "Voice · Zmień zasięg głosu",
    push_to_talk = "Voice · Przytrzymaj, aby mówić przez radio",
    radio_volume = "Głośność radia",
    call_volume = "Głośność rozmów",
    radio_receive = "Odbiór radiowy",
    primary_radio = "Radio główne",
    secondary_radio = "Radio dodatkowe",
    radio_output = "Wyjście dźwięku radia głównego",
    secondary_radio_output = "Wyjście dźwięku radia dodatkowego",
    output_left = "Lewo",
    output_center = "Środek",
    output_right = "Prawo",
    close = "Zamknij",
    game_settings = "Ustawienia głosu w FiveM",
    voice_enabled = "Czat głosowy",
    mic_enabled = "Mikrofon",
    voice_mode = "Tryb czatu głosowego",
    voice_activated = "Aktywacja głosem",
    voice_ptt = "Przytrzymaj, aby mówić",
    voice_volume = "Głośność czatu głosowego",
    mic_volume = "Głośność mikrofonu",
    mic_sensitivity = "Czułość mikrofonu",
    echo_cancellation = "Usuwanie echa",
    mic_normalization = "Normalizacja poziomu mikrofonu",
    noise_suppression = "Redukcja szumów",
    voice_bitrate = "Przepływność",
    enabled = "Włączone",
    disabled = "Wyłączone",
    station = {
        start = "Włącz mikrofon",
        stop = "Wyłącz mikrofon",
        on = "Mikrofon włączony",
        off = "Mikrofon wyłączony",
        admin = {
            usage = "Użyj /%s place [profil] lub /%s remove.",
            placed = "Tymczasowy mikrofon ustawiony.",
            removed = "Tymczasowy mikrofon usunięty.",
            already_here = "W pobliżu jest już tymczasowy mikrofon.",
            none_nearby = "Podejdź do tymczasowego mikrofonu, aby go usunąć.",
            position_unavailable = "Twoja pozycja jest niedostępna. Spróbuj ponownie po wczytaniu postaci."
        },
        errors = {
            megaphone_station = "Ten mikrofon jest niedostępny.",
            megaphone_station_range = "Podejdź bliżej mikrofonu.",
            megaphone_station_busy = "Ktoś już używa tego mikrofonu.",
            megaphone_busy = "Inny zasób steruje teraz wzmocnieniem twojego głosu."
        }
    },
    mute_hud = {
        title = "Czat głosowy wyciszony",
        duration = "Czas trwania",
        reason = "Powód",
        unlimited = "Bezterminowo",
        no_reason = "Nie podano powodu",
        hour = "godz.",
        minute = "min",
        second = "s"
    },
    connecting = "Łączenie z czatem głosowym…",
    errors = {
        not_ready = "Łączenie z czatem głosowym nadal trwa.",
        voice_conflict = "pma-voice nadal działa.",
        voice_disabled = "Czat głosowy serwera jest wyłączony.",
        mumble_enabled = "Wyłącz zgodność z Mumble w Enhanced, aby używać Sky Voice.",
        artifact_unsupported = "Ta wersja serwera nie udostępnia natywnych funkcji głosowych Enhanced.",
        radio_denied = "Nie masz dostępu do tego kanału.",
        radio_output_unavailable = "Nie udało się zmienić wyjścia dźwięku radia.",
        invalid_setting = "Wpisz poprawną wartość.",
        capacity = "Serwer głosowy nie mógł przydzielić kanału.",
        slow_down = "Poczekaj chwilę.",
        timeout = "Serwer nie potwierdził zmiany.",
        admin_denied = "Nie masz uprawnień do zmiany ustawień serwera.",
        range_edit_disabled = "Ten serwer zarządza zasięgami głosu w pliku konfiguracyjnym.",
        call_authorization_required = "Zasób telefonu musi autoryzować tę rozmowę na serwerze.",
        unsupported_backend = "Ta opcja jest niedostępna w tym systemie głosowym.",
        invalid_profile = "Wpisz nazwy i różne zasięgi głosu.",
        stale_settings = "Ustawienia zmieniły się podczas edycji. Wyświetlono najnowsze wartości.",
        save_failed = "Serwer nie mógł zapisać ustawień."
    }
}
