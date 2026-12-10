VoiceLocales["fr"] = {
    language = "fr",
    settings_title = "Paramètres vocaux",
    management_title = "Gestion de la voix",
    chat_suggestions = {
        Settings = { help = "Ouvre ou ferme les paramètres vocaux." },
        Admin = { help = "Ouvre la gestion de la voix du serveur." },
        Microphone = {
            help = "Place ou retire un microphone temporaire.",
            params = {
                { name = "Action", help = "Utilisez place ou remove." },
                { name = "Profil", help = "Facultatif avec place. Le profil par défaut est microphone." }
            }
        },
        Cycle = { help = "Passe à la portée vocale suivante." },
        Volume = {
            help = "Règle le volume de la radio et des appels.",
            params = { { name = "Volume", help = "De 0 à 100 pour cent." } }
        },
        Intent = {
            help = "Règle le mode audio du microphone.",
            params = { { name = "Mode", help = "Utilisez speech ou music." } }
        },
        Mute = {
            help = "Coupe ou rétablit la voix d’un joueur.",
            params = {
                { name = "ID serveur", help = "Identifiant du joueur sur le serveur." },
                { name = "Secondes", help = "Facultatif. 900 par défaut. Utilisez 0 pour couper la voix sans limite de durée." },
                { name = "Motif", help = "Motif facultatif de la mise en sourdine." }
            }
        }
    },
    personal = "Personnel",
    administration = "Administration",
    mode = "Portée vocale",
    distances = "Portées vocales",
    mode_name = "Nom",
    add_mode = "Ajouter une portée",
    remove_mode = "Supprimer une portée",
    distance_unit = "m",
    default_mode = "Mode vocal par défaut",
    save = "Enregistrer les paramètres",
    saved = "Paramètres du serveur enregistrés.",
    whisper = "Chuchoter",
    normal = "Normal",
    shout = "Crier",
    range_hud_custom = "Personnalisé",
    range_hud_megaphone = "Mégaphone",
    range_hud_microphone = "Microphone",
    hud_radio = "Radio",
    hud_secondary_radio = "Radio secondaire",
    hud_radio_connected = "Connectée",
    hud_call = "Appel en cours",
    teamSpeakDisconnected = "En attente du plugin Sky Voice dans TeamSpeak 3.",
    teamSpeakSecondaryVolume = "Volume de la radio secondaire",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak déconnecté",
        muted = "Voix coupée",
        voice_off = "Chat vocal désactivé",
        mic_off = "Microphone coupé",
        unavailable = "Voix indisponible"
    },
    hud = "HUD",
    hud_reset = "Réinitialiser",
    hud_range_enabled = "Affichage de la portée vocale",
    hud_range_position = "Position de la portée vocale",
    hud_mute_enabled = "Avis de mise en sourdine",
    hud_mute_position = "Position de l’avis de mise en sourdine",
    hud_positions = {
        ["top-left"] = "En haut à gauche",
        ["top-center"] = "En haut au centre",
        ["top-right"] = "En haut à droite",
        ["center-left"] = "Au milieu à gauche",
        ["center"] = "Centre",
        ["center-right"] = "Au milieu à droite",
        ["bottom-left"] = "En bas à gauche",
        ["bottom-center"] = "En bas au centre",
        ["bottom-right"] = "En bas à droite"
    },
    cycle = "Voice · Changer la portée vocale",
    push_to_talk = "Voice · Appuyer pour parler à la radio",
    radio_volume = "Volume de la radio",
    call_volume = "Volume des appels",
    radio_receive = "Réception radio",
    primary_radio = "Radio principale",
    secondary_radio = "Radio secondaire",
    radio_output = "Sortie de la radio principale",
    secondary_radio_output = "Sortie de la radio secondaire",
    output_left = "Gauche",
    output_center = "Centre",
    output_right = "Droite",
    close = "Fermer",
    game_settings = "Paramètres vocaux de FiveM",
    voice_enabled = "Chat vocal",
    mic_enabled = "Microphone",
    voice_mode = "Mode du chat vocal",
    voice_activated = "Activé par la voix",
    voice_ptt = "Appuyer pour parler",
    voice_volume = "Volume du chat vocal",
    mic_volume = "Volume du microphone",
    mic_sensitivity = "Sensibilité du microphone",
    echo_cancellation = "Annulation de l’écho",
    mic_normalization = "Normalisation du niveau du microphone",
    noise_suppression = "Réduction du bruit",
    voice_bitrate = "Débit binaire",
    enabled = "Activé",
    disabled = "Désactivé",
    station = {
        start = "Activer le microphone",
        stop = "Désactiver le microphone",
        on = "Microphone activé",
        off = "Microphone désactivé",
        admin = {
            usage = "Utilisez /%s place [profil] ou /%s remove.",
            placed = "Microphone temporaire placé.",
            removed = "Microphone temporaire retiré.",
            already_here = "Il y a déjà un microphone temporaire à proximité.",
            none_nearby = "Approchez-vous du microphone temporaire pour le retirer.",
            position_unavailable = "Votre position est indisponible. Réessayez une fois votre personnage apparu."
        },
        errors = {
            megaphone_station = "Ce microphone n’est pas disponible.",
            megaphone_station_range = "Approchez-vous du microphone.",
            megaphone_station_busy = "Quelqu’un utilise déjà ce microphone.",
            megaphone_busy = "Une autre ressource gère actuellement l’amplification de votre voix."
        }
    },
    mute_hud = {
        title = "Chat vocal coupé",
        duration = "Durée",
        reason = "Motif",
        unlimited = "Sans limite de durée",
        no_reason = "Aucun motif indiqué",
        hour = "h",
        minute = "min",
        second = "s"
    },
    connecting = "Connexion au chat vocal…",
    errors = {
        not_ready = "La connexion au chat vocal est en cours.",
        voice_conflict = "pma-voice est toujours actif.",
        voice_disabled = "Le chat vocal du serveur est désactivé.",
        mumble_enabled = "Désactivez la compatibilité Mumble sur Enhanced pour utiliser Sky Voice.",
        artifact_unsupported = "Cette version du serveur ne fournit pas les fonctions vocales natives d’Enhanced.",
        radio_denied = "Vous n’avez pas accès à ce canal.",
        radio_output_unavailable = "Impossible de changer la sortie radio.",
        invalid_setting = "Saisissez une valeur valide.",
        capacity = "Le serveur vocal n’a pas pu attribuer de canal.",
        slow_down = "Patientez un instant.",
        timeout = "Le serveur n’a pas confirmé le changement.",
        admin_denied = "Vous n’êtes pas autorisé à modifier les paramètres du serveur.",
        range_edit_disabled = "Ce serveur gère les portées vocales dans son fichier de configuration.",
        call_authorization_required = "La ressource de téléphonie doit autoriser cet appel côté serveur.",
        unsupported_backend = "Cette option est indisponible avec ce système vocal.",
        invalid_profile = "Saisissez les noms et des portées vocales distinctes.",
        stale_settings = "Les paramètres ont changé pendant la modification. Les dernières valeurs sont affichées.",
        save_failed = "Le serveur n’a pas pu enregistrer les paramètres."
    }
}
