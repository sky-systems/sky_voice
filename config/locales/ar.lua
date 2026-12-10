VoiceLocales["ar"] = {
    language = "ar",
    settings_title = "إعدادات الصوت",
    management_title = "إدارة الصوت",
    chat_suggestions = {
        Settings = { help = "افتح إعدادات الصوت أو أغلقها." },
        Admin = { help = "افتح إدارة الصوت للخادم." },
        Microphone = {
            help = "ضع ميكروفونًا مؤقتًا أو أزله.",
            params = {
                { name = "الإجراء", help = "استخدم place أو remove." },
                { name = "الملف التعريفي", help = "اختياري مع place. الملف الافتراضي هو microphone." }
            }
        },
        Cycle = { help = "انتقل إلى نطاق التحدث التالي." },
        Volume = {
            help = "اضبط مستوى صوت اللاسلكي والمكالمات.",
            params = { { name = "مستوى الصوت", help = "من 0 إلى 100 بالمئة." } }
        },
        Intent = {
            help = "اضبط وضع صوت الميكروفون.",
            params = { { name = "الوضع", help = "استخدم speech أو music." } }
        },
        Mute = {
            help = "اكتم صوت لاعب أو ألغِ كتمه.",
            params = {
                { name = "معرّف الخادم", help = "معرّف اللاعب في الخادم." },
                { name = "الثواني", help = "اختياري. القيمة الافتراضية 900. استخدم 0 للكتم إلى أجل غير محدد." },
                { name = "السبب", help = "سبب اختياري للكتم." }
            }
        }
    },
    personal = "شخصي",
    administration = "الإدارة",
    mode = "نطاق التحدث",
    distances = "نطاقات التحدث",
    mode_name = "الاسم",
    add_mode = "إضافة نطاق",
    remove_mode = "إزالة نطاق",
    distance_unit = "م",
    default_mode = "وضع التحدث الافتراضي",
    save = "حفظ الإعدادات",
    saved = "تم حفظ إعدادات الخادم.",
    whisper = "همس",
    normal = "عادي",
    shout = "صياح",
    range_hud_custom = "مخصص",
    range_hud_megaphone = "مكبّر صوت",
    range_hud_microphone = "ميكروفون",
    hud_radio = "لاسلكي",
    hud_secondary_radio = "اللاسلكي الثانوي",
    hud_radio_connected = "متصل",
    hud_call = "مكالمة جارية",
    teamSpeakDisconnected = "بانتظار إضافة Sky Voice في TeamSpeak 3.",
    teamSpeakSecondaryVolume = "مستوى صوت الراديو الثانوي",
    hud_voice = {
        teamspeak_disconnected = "انقطع اتصال TeamSpeak",
        muted = "مكتوم",
        voice_off = "المحادثة الصوتية متوقفة",
        mic_off = "الميكروفون متوقف",
        unavailable = "الصوت غير متاح"
    },
    hud = "HUD",
    hud_reset = "إعادة الضبط",
    hud_range_enabled = "عرض نطاق التحدث",
    hud_range_position = "موضع عرض نطاق التحدث",
    hud_mute_enabled = "إشعار الكتم",
    hud_mute_position = "موضع إشعار الكتم",
    hud_positions = {
        ["top-left"] = "أعلى اليسار",
        ["top-center"] = "أعلى الوسط",
        ["top-right"] = "أعلى اليمين",
        ["center-left"] = "منتصف اليسار",
        ["center"] = "الوسط",
        ["center-right"] = "منتصف اليمين",
        ["bottom-left"] = "أسفل اليسار",
        ["bottom-center"] = "أسفل الوسط",
        ["bottom-right"] = "أسفل اليمين"
    },
    cycle = "Voice · تبديل نطاق التحدث",
    push_to_talk = "Voice · اضغط للتحدث عبر اللاسلكي",
    radio_volume = "مستوى صوت اللاسلكي",
    call_volume = "مستوى صوت المكالمات",
    radio_receive = "استقبال اللاسلكي",
    primary_radio = "اللاسلكي الرئيسي",
    secondary_radio = "اللاسلكي الثانوي",
    radio_output = "مخرج صوت اللاسلكي الرئيسي",
    secondary_radio_output = "مخرج صوت اللاسلكي الثانوي",
    output_left = "يسار",
    output_center = "الوسط",
    output_right = "يمين",
    close = "إغلاق",
    game_settings = "إعدادات الصوت في FiveM",
    voice_enabled = "المحادثة الصوتية",
    mic_enabled = "الميكروفون",
    voice_mode = "وضع المحادثة الصوتية",
    voice_activated = "التفعيل بالصوت",
    voice_ptt = "اضغط للتحدث",
    voice_volume = "مستوى صوت المحادثة",
    mic_volume = "مستوى صوت الميكروفون",
    mic_sensitivity = "حساسية الميكروفون",
    echo_cancellation = "إلغاء الصدى",
    mic_normalization = "توحيد مستوى الميكروفون",
    noise_suppression = "تقليل الضوضاء",
    voice_bitrate = "معدل البت",
    enabled = "تشغيل",
    disabled = "إيقاف",
    station = {
        start = "شغّل الميكروفون",
        stop = "أوقف الميكروفون",
        on = "الميكروفون قيد التشغيل",
        off = "الميكروفون متوقف",
        admin = {
            usage = "استخدم ⁦/%s place [profile]⁩ أو ⁦/%s remove⁩.",
            placed = "تم وضع ميكروفون مؤقت.",
            removed = "تمت إزالة الميكروفون المؤقت.",
            already_here = "يوجد ميكروفون مؤقت بالفعل بالقرب منك.",
            none_nearby = "اقترب من الميكروفون المؤقت لإزالته.",
            position_unavailable = "موقعك غير متاح. حاول مجددًا بعد ظهور شخصيتك في اللعبة."
        },
        errors = {
            megaphone_station = "هذا الميكروفون غير متاح.",
            megaphone_station_range = "اقترب من الميكروفون.",
            megaphone_station_busy = "يستخدم شخص آخر هذا الميكروفون بالفعل.",
            megaphone_busy = "يتحكم مورد آخر حاليًا في تضخيم صوتك."
        }
    },
    mute_hud = {
        title = "تم كتم المحادثة الصوتية",
        duration = "المدة",
        reason = "السبب",
        unlimited = "غير محدد المدة",
        no_reason = "لم يُذكر سبب",
        hour = "س",
        minute = "د",
        second = "ث"
    },
    connecting = "جارٍ الاتصال بالمحادثة الصوتية…",
    errors = {
        not_ready = "لا يزال الاتصال بالمحادثة الصوتية جارياً.",
        voice_conflict = "لا يزال pma-voice يعمل.",
        voice_disabled = "المحادثة الصوتية معطلة على الخادم.",
        mumble_enabled = "عطّل توافق Mumble في Enhanced لاستخدام Sky Voice.",
        artifact_unsupported = "إصدار الخادم هذا لا يوفّر وظائف الصوت الأصلية في Enhanced.",
        radio_denied = "ليس لديك إذن بدخول هذه القناة.",
        radio_output_unavailable = "تعذر تغيير مخرج صوت اللاسلكي.",
        invalid_setting = "أدخل قيمة صالحة.",
        capacity = "لم يتمكن خادم الصوت من تخصيص قناة.",
        slow_down = "انتظر لحظة.",
        timeout = "لم يؤكد الخادم التغيير.",
        admin_denied = "ليست لديك صلاحية تغيير إعدادات الخادم.",
        range_edit_disabled = "يدير هذا الخادم نطاقات التحدث في ملف الإعدادات.",
        call_authorization_required = "يجب أن يسمح مورد الهاتف بهذه المكالمة على الخادم.",
        unsupported_backend = "هذا الخيار غير متاح في نظام الصوت الحالي.",
        invalid_profile = "أدخل أسماء ونطاقات تحدث مختلفة.",
        stale_settings = "تغيرت الإعدادات أثناء التعديل. تُعرض الآن أحدث القيم.",
        save_failed = "تعذر على الخادم حفظ الإعدادات."
    }
}
