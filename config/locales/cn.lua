VoiceLocales["cn"] = {
    language = "zh-CN",
    settings_title = "语音设置",
    management_title = "语音管理",
    chat_suggestions = {
        Settings = { help = "打开或关闭语音设置。" },
        Admin = { help = "打开服务器语音管理。" },
        Microphone = {
            help = "放置或移除临时麦克风。",
            params = {
                { name = "操作", help = "使用 place 或 remove。" },
                { name = "配置方案", help = "使用 place 时可选。默认方案为 microphone。" }
            }
        },
        Cycle = { help = "切换到下一个语音范围。" },
        Volume = {
            help = "设置对讲机和通话音量。",
            params = { { name = "音量", help = "0 至 100%。" } }
        },
        Intent = {
            help = "设置麦克风的音频模式。",
            params = { { name = "模式", help = "使用 speech 或 music。" } }
        },
        Mute = {
            help = "将玩家静音或解除静音。",
            params = {
                { name = "服务器 ID", help = "该玩家在服务器上的 ID。" },
                { name = "秒数", help = "可选。默认为 900 秒。输入 0 表示无限期静音。" },
                { name = "原因", help = "可选的静音原因。" }
            }
        }
    },
    personal = "个人",
    administration = "管理",
    mode = "语音范围",
    distances = "语音范围列表",
    mode_name = "名称",
    add_mode = "添加范围",
    remove_mode = "移除范围",
    distance_unit = "米",
    default_mode = "默认说话模式",
    save = "保存设置",
    saved = "服务器设置已保存。",
    whisper = "耳语",
    normal = "正常",
    shout = "喊话",
    range_hud_custom = "自定义",
    range_hud_megaphone = "扩音器",
    range_hud_microphone = "麦克风",
    hud_radio = "对讲机",
    hud_secondary_radio = "副对讲机",
    hud_radio_connected = "已连接",
    hud_call = "通话中",
    teamSpeakDisconnected = "正在等待 TeamSpeak 3 中的 Sky Voice 插件。",
    teamSpeakSecondaryVolume = "副频道音量",
    hud_voice = {
        teamspeak_disconnected = "TeamSpeak 已断开",
        muted = "已静音",
        voice_off = "语音聊天已关闭",
        mic_off = "麦克风已关闭",
        unavailable = "语音不可用"
    },
    hud = "HUD",
    hud_reset = "重置",
    hud_range_enabled = "语音范围 HUD",
    hud_range_position = "语音范围显示位置",
    hud_mute_enabled = "静音通知",
    hud_mute_position = "静音通知位置",
    hud_positions = {
        ["top-left"] = "左上",
        ["top-center"] = "上方居中",
        ["top-right"] = "右上",
        ["center-left"] = "左侧居中",
        ["center"] = "居中",
        ["center-right"] = "右侧居中",
        ["bottom-left"] = "左下",
        ["bottom-center"] = "下方居中",
        ["bottom-right"] = "右下"
    },
    cycle = "Voice · 切换语音范围",
    push_to_talk = "Voice · 按住通过对讲机讲话",
    radio_volume = "对讲机音量",
    call_volume = "通话音量",
    radio_receive = "对讲机接收",
    primary_radio = "主对讲机",
    secondary_radio = "副对讲机",
    radio_output = "主对讲机输出",
    secondary_radio_output = "副对讲机输出",
    output_left = "左侧",
    output_center = "居中",
    output_right = "右侧",
    close = "关闭",
    game_settings = "FiveM 语音设置",
    voice_enabled = "语音聊天",
    mic_enabled = "麦克风",
    voice_mode = "语音聊天模式",
    voice_activated = "语音激活",
    voice_ptt = "按键说话",
    voice_volume = "语音聊天音量",
    mic_volume = "麦克风音量",
    mic_sensitivity = "麦克风灵敏度",
    echo_cancellation = "回声消除",
    mic_normalization = "麦克风音量归一化",
    noise_suppression = "噪声抑制",
    voice_bitrate = "比特率",
    enabled = "开启",
    disabled = "关闭",
    station = {
        start = "打开麦克风",
        stop = "关闭麦克风",
        on = "麦克风已打开",
        off = "麦克风已关闭",
        admin = {
            usage = "使用 /%s place [配置方案] 或 /%s remove。",
            placed = "已放置临时麦克风。",
            removed = "已移除临时麦克风。",
            already_here = "附近已有一个临时麦克风。",
            none_nearby = "请靠近临时麦克风以将其移除。",
            position_unavailable = "无法获取你的位置。请在角色进入游戏后重试。"
        },
        errors = {
            megaphone_station = "此麦克风不可用。",
            megaphone_station_range = "请靠近麦克风。",
            megaphone_station_busy = "已有其他玩家在使用此麦克风。",
            megaphone_busy = "另一个资源正在控制你的语音放大。"
        }
    },
    mute_hud = {
        title = "语音聊天已静音",
        duration = "时长",
        reason = "原因",
        unlimited = "无限期",
        no_reason = "未提供原因",
        hour = "小时",
        minute = "分钟",
        second = "秒"
    },
    connecting = "正在连接语音聊天…",
    errors = {
        not_ready = "语音聊天仍在连接中。",
        voice_conflict = "pma-voice 仍在运行。",
        voice_disabled = "服务器语音聊天已禁用。",
        mumble_enabled = "请关闭 Enhanced 的 Mumble 兼容模式以使用 Sky Voice。",
        artifact_unsupported = "当前服务器版本不提供 Enhanced 原生语音功能。",
        radio_denied = "你没有权限进入该频道。",
        radio_output_unavailable = "无法更改对讲机的输出。",
        invalid_setting = "请输入有效值。",
        capacity = "语音服务器无法分配频道。",
        slow_down = "请稍等片刻。",
        timeout = "服务器未确认更改。",
        admin_denied = "你没有权限更改服务器设置。",
        range_edit_disabled = "此服务器在配置文件中管理语音范围。",
        call_authorization_required = "电话资源必须在服务器端授权此通话。",
        unsupported_backend = "当前语音系统不支持此选项。",
        invalid_profile = "请输入名称，并为每个预设填写不同的语音范围。",
        stale_settings = "编辑期间设置已更改。当前显示的是最新值。",
        save_failed = "服务器无法保存设置。"
    }
}
