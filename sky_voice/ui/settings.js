"use strict";

const view = document.getElementById("settings");
const stationHint = document.getElementById("station-hint");
const stationHintKey = document.getElementById("station-hint-key");
const stationHintText = document.getElementById("station-hint-text");
const rangeAnchor = document.getElementById("range-anchor");
const muteAnchor = document.getElementById("mute-anchor");
const rangeHud = document.getElementById("range-hud");
const rangeHudPrimary = document.getElementById("range-hud-primary");
const rangeHudReading = document.getElementById("range-hud-reading");
const rangeHudMode = document.getElementById("range-hud-mode");
const rangeHudDistance = document.getElementById("range-hud-distance");
const rangeHudStatus = document.getElementById("range-hud-status");
const rangeHudConnections = document.getElementById("range-hud-connections");
const rangeHudRadio = document.getElementById("range-hud-radio");
const rangeHudSecondaryRadio = document.getElementById("range-hud-secondary-radio");
const rangeHudCall = document.getElementById("range-hud-call");
const muteHud = document.getElementById("mute-hud");
const muteHudTitle = document.getElementById("mute-hud-title");
const muteDurationLabel = document.getElementById("mute-duration-label");
const muteDuration = document.getElementById("mute-duration");
const muteReasonLabel = document.getElementById("mute-reason-label");
const muteReason = document.getElementById("mute-reason");
const title = document.getElementById("title");
const close = document.getElementById("close");
const controls = document.getElementById("controls");
const tabs = document.getElementById("tabs");
const personalTab = document.getElementById("personal-tab");
const serverTab = document.getElementById("server-tab");
const personalPanel = document.getElementById("personal-panel");
const serverPanel = document.getElementById("server-panel");
const serverForm = document.getElementById("server-form");
const defaultMode = document.getElementById("default-mode");
const footer = document.getElementById("settings-footer");
const saveActions = document.getElementById("save-actions");
const saveStatus = document.getElementById("save-status");
const distances = document.getElementById("distances");
const addDistance = document.getElementById("add-distance");
const gameSettings = document.getElementById("game-settings");
const gameValues = document.getElementById("game-values");
const hudSettings = document.getElementById("hud-settings");
const hudInputs = hudSettings.querySelectorAll("select");
const hudReset = document.getElementById("hud-reset");
const status = document.getElementById("status");
const error = document.getElementById("error");
const modes = document.getElementById("modes");
const playback = document.getElementById("playback");
const secondaryVolumeRow = document.getElementById("secondary-radio-volume-row");
const secondaryVolumeLabel = document.getElementById("secondary-radio-volume-label");
const radioOutputs = document.getElementById("radio-outputs");
const teamSpeakPlayback = document.getElementById("teamspeak-playback");
const micClickMode = document.getElementById("mic-click-mode");
const playbackFields = Array.from(playback.querySelectorAll("input, select"), (input) => {
    const reading = playback.querySelector(`output[for="${input.id}"]`);
    if (reading) return { input, reading, key: input.name, callback: "volume" };
    if (input.name === "spatial_voice") return { input, key: input.name, callback: "spatialVoice" };
    return { input, key: input.name + "_output", callback: "playbackOutput" };
});

let data;
let session = 0;
let busy = false;
let pane = "personal";
let modeButtons = [];
let modeDraft = [];
const clickAudio = {};
let teamspeakStatus;
let monitorConnection = false;

async function post(route, payload = {}) {
    const response = await fetch("https://" + GetParentResourceName() + "/" + route, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload)
    });
    if (!response.ok) throw new Error("NUI request failed");
    return response.json();
}

function showError(code) {
    error.textContent = code ? data.labels.errors[code] || data.labels.errors.invalid_setting : "";
    error.hidden = !code;
}

function renderVoiceStatus({ state, labels, teamspeak }) {
    const blocked = !state || Boolean(state.error);
    const waiting = teamspeak && (!state?.teamspeak_connected || teamspeakStatus === "paused");
    controls.hidden = blocked;
    status.hidden = !blocked && !waiting;
    if (status.hidden) return;
    let text = labels.connecting;
    if (state?.error) text = state.error_text || labels.errors[state.error] || labels.errors.invalid_setting;
    else if (waiting && teamspeakStatus !== "connecting") text = teamspeak.status?.[teamspeakStatus] || teamspeak.disconnected;
    if (text !== status.textContent) status.textContent = text;
}

window.addEventListener("sky_voice:teamspeakStatus", ({ detail }) => {
    teamspeakStatus = detail;
    if (data?.open) renderVoiceStatus(data);
    if (monitorConnection) {
        post("voiceConnectionDiagnostic", { status: detail ?? false }).catch(() => {});
    }
});

function setBusy(value) {
    busy = value;
    controls.setAttribute("aria-busy", String(value));
    for (const button of modeButtons) button.disabled = value;
    micClickMode.disabled = value;
    for (const input of hudInputs) input.disabled = value;
    hudReset.disabled = value;
    for (const field of serverForm.elements) field.disabled = value;
    addDistance.disabled = value || modeDraft.length >= data.max_modes;
    if (modeDraft.length <= 1) {
        const remove = distances.querySelector(".remove-mode");
        if (remove) remove.disabled = true;
    }
}

function showPane(next) {
    pane = next === "server" && data.admin ? "server" : "personal";
    const showServer = pane === "server";
    footer.classList.toggle("footer-admin", showServer && data.admin.can_edit_ranges);
    saveActions.hidden = !showServer || !data.admin.can_edit_ranges;
    serverForm.hidden = !showServer || !data.admin.can_edit_ranges;
    view.classList.toggle("management-open", showServer);
    window.dispatchEvent(new CustomEvent("sky_voice:managementPane", {
        detail: { active: showServer && data.open, labels: data.management_labels, errors: data.labels.errors, map: showServer && data.admin.map }
    }));
    const heading = showServer ? data.labels.management_title : data.labels.settings_title;
    if (title.textContent !== heading) {
        title.textContent = heading;
        document.title = heading;
    }
    personalTab.setAttribute("aria-selected", String(!showServer));
    personalTab.tabIndex = showServer ? -1 : 0;
    serverTab.setAttribute("aria-selected", String(showServer));
    serverTab.tabIndex = showServer ? 0 : -1;
    personalPanel.hidden = showServer;
    serverPanel.hidden = !showServer;
}

function applyLabels(message) {
    const { labels } = message;
    document.documentElement.lang = labels.language;
    view.dir = labels.language === "ar" ? "rtl" : "ltr";
    for (const node of view.querySelectorAll("[data-label]")) {
        node.textContent = labels[node.dataset.label];
    }
    for (const select of hudSettings.querySelectorAll("[data-hud-position]")) {
        const options = (message.hud?.positions || []).map(position => new Option(labels.hud_positions[position], position));
        select.replaceChildren(...options);
    }
    close.setAttribute("aria-label", labels.close);
}

function renderHudSettings(hud) {
    hudSettings.hidden = !hud;
    if (!hud) return;
    for (const input of hudInputs) input.value = String(hud[input.name]);
}

function modeLabel(mode, labels) {
    return mode.label || labels[mode.name] || mode.name || labels.mode_name;
}

function renderModeDraft(defaultIndex) {
    const { labels, max_proximity_distance: maxDistance } = data;
    defaultMode.replaceChildren(...modeDraft.map((mode, index) => new Option(modeLabel(mode, labels), index + 1)));
    defaultMode.value = defaultIndex;
    const rows = modeDraft.map((mode, index) => {
        const row = document.createElement("div");
        row.className = "distance";
        const name = document.createElement("input");
        name.type = "text";
        name.value = mode.label || "";
        name.maxLength = 48;
        name.placeholder = labels[mode.name] || mode.name || labels.mode_name;
        name.setAttribute("aria-label", labels.mode_name + " " + (index + 1));
        name.required = !mode.name || mode.name.startsWith("custom_");
        name.addEventListener("input", () => {
            mode.label = name.value;
            defaultMode.options[index].textContent = modeLabel(mode, labels);
        });
        const field = document.createElement("input");
        field.type = "number";
        field.inputMode = "decimal";
        field.value = Number.isFinite(mode.distance) ? mode.distance : "";
        field.min = "0.5";
        field.step = "0.1";
        field.max = maxDistance;
        field.required = true;
        field.setAttribute("aria-label", labels.mode + " " + (index + 1));
        field.addEventListener("input", () => { mode.distance = field.valueAsNumber; });
        const input = document.createElement("div");
        input.className = "distance-input";
        const unit = document.createElement("span");
        unit.textContent = labels.distance_unit;
        input.append(field, unit);
        const remove = document.createElement("button");
        remove.type = "button";
        remove.className = "small-action remove-mode";
        remove.textContent = "−";
        remove.setAttribute("aria-label", labels.remove_mode + " " + (index + 1));
        remove.addEventListener("click", () => {
            const selected = Number(defaultMode.value);
            modeDraft.splice(index, 1);
            renderModeDraft(Math.min(modeDraft.length, selected - (index + 1 < selected ? 1 : 0)));
            (distances.children[Math.min(index, modeDraft.length - 1)].querySelector("input")).focus();
            saveStatus.hidden = true;
        });
        row.append(name, input, remove);
        return row;
    });
    distances.replaceChildren(...rows);
    setBusy(busy);
}

function applyModes(message) {
    const { labels } = message;
    const number = new Intl.NumberFormat(labels.language);
    modeButtons = message.modes.map((mode, index) => {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "mode";
        const name = document.createElement("span");
        name.textContent = modeLabel(mode, labels);
        const distance = document.createElement("small");
        distance.textContent = number.format(mode.distance) + " " + labels.distance_unit;
        button.append(name, distance);
        button.addEventListener("click", () => change("mode", index + 1));
        return button;
    });
    modes.replaceChildren(...modeButtons);
}

function showGameSettings(values, labels) {
    const rows = (values || []).flatMap(([key, value]) => {
        if (!labels[key]) return [];
        const term = document.createElement("dt");
        term.textContent = labels[key];
        const reading = document.createElement("dd");
        reading.textContent = typeof value === "boolean" ? labels[value ? "enabled" : "disabled"]
            : key === "voice_bitrate" ? value + " kbps" : labels[value] || String(value);
        return [term, reading];
    });
    gameSettings.hidden = rows.length === 0;
    gameValues.replaceChildren(...rows);
}

function render(message) {
    const wasOpen = data && data.open;
    const previousAdmin = data && data.admin;
    const languageChanged = !data || data.labels.language !== message.labels.language;
    if (languageChanged) applyLabels(message);
    if (languageChanged || data.profile_revision !== message.profile_revision || data.mode_version !== message.mode_version) applyModes(message);
    data = message;
    view.hidden = !message.open;
    if (wasOpen !== message.open) {
        session += 1;
        busy = false;
        for (const { input } of playbackFields) input.disabled = false;
        showError();
        saveStatus.hidden = true;
        if (!wasOpen) gameSettings.open = false;
    }
    if (!message.open) {
        window.dispatchEvent(new CustomEvent("sky_voice:managementPane", { detail: { active: false } }));
        return;
    }

    const { state, labels, open_admin: openAdmin } = message;
    tabs.hidden = !message.admin;
    const nextPane = wasOpen ? pane : "personal";
    showPane(openAdmin ? "server" : nextPane);
    if (message.admin && (!wasOpen || !previousAdmin || languageChanged || message.admin.revision !== previousAdmin.revision)) {
        modeDraft = message.admin.modes.map((mode) => ({ ...mode }));
        renderModeDraft(message.admin.default_mode);
    }
    renderVoiceStatus(message);
    renderHudSettings(message.hud);
    if (!wasOpen || languageChanged) showGameSettings(message.game_voice, labels);

    playback.hidden = !message.playback;
    secondaryVolumeRow.hidden = !message.teamspeak;
    secondaryVolumeLabel.textContent = message.teamspeak?.secondary_volume || "";
    radioOutputs.hidden = !message.playback?.radio_output;
    teamSpeakPlayback.hidden = !message.teamspeak;
    for (const field of playbackFields) {
        const value = message.playback?.[field.key];
        if (value !== undefined && !field.input.disabled && (!wasOpen || document.activeElement !== field.input)) {
            setPlaybackField(field, value);
        }
    }
    micClickMode.value = message.mic_click_mode || "script";

    if (state && !state.error) {
        for (const [index, button] of modeButtons.entries()) {
            button.setAttribute("aria-pressed", String((message.mode_index || state.mode) === index + 1));
        }
    }
    setBusy(busy);
    if (openAdmin) {
        showError(message.admin ? undefined : "admin_denied");
        (message.admin ? serverTab : close).focus();
    } else if (!wasOpen) {
        close.focus();
    }
}

async function change(kind, value) {
    if (busy) return;
    const currentSession = session;
    showError();
    saveStatus.hidden = true;
    setBusy(true);
    try {
        const result = await post("change", { kind, value });
        if (session === currentSession) {
            showError(result.ok ? undefined : result.error);
            if (result.ok && kind === "hud") data.hud = result.hud;
            if (result.ok && kind === "mic_click_mode") data.mic_click_mode = value;
            if (result.ok && kind === "admin") {
                saveStatus.textContent = data.labels.saved;
                saveStatus.hidden = false;
            }
        }
    } catch {
        if (session === currentSession) showError("timeout");
    } finally {
        if (session === currentSession) {
            if (kind === "hud") renderHudSettings(data.hud);
            if (kind === "mic_click_mode") micClickMode.value = data.mic_click_mode || "script";
            setBusy(false);
        }
    }
}

async function closeSettings() {
    try {
        await post("close");
    } catch {
        showError("timeout");
    }
}

personalTab.addEventListener("click", () => { showPane("personal"); showError(); });
serverTab.addEventListener("click", () => { showPane("server"); showError(); });
tabs.addEventListener("keydown", (event) => {
    if (!["ArrowLeft", "ArrowRight", "Home", "End"].includes(event.key)) return;
    event.preventDefault();
    const next = event.key === "Home" ? "personal" : event.key === "End" ? "server"
        : pane === "personal" ? "server" : "personal";
    showPane(next);
    showError();
    (pane === "server" ? serverTab : personalTab).focus();
});
serverForm.addEventListener("input", () => { saveStatus.hidden = true; });
addDistance.addEventListener("click", () => {
    if (busy || modeDraft.length >= data.max_modes) return;
    const distance = modeDraft[modeDraft.length - 1].distance + 2;
    modeDraft.push({ label: "", distance: distance <= data.max_proximity_distance ? distance : undefined });
    renderModeDraft(Number(defaultMode.value));
    distances.lastElementChild.querySelector("input").focus();
    saveStatus.hidden = true;
});
serverForm.addEventListener("submit", (event) => {
    event.preventDefault();
    if (!data.admin?.can_edit_ranges) return;
    change("admin", {
        modes: modeDraft.map((mode) => ({ name: mode.name, label: mode.label || undefined, distance: mode.distance })),
        default_mode: Number(defaultMode.value),
        revision: data.admin.revision
    });
});
close.addEventListener("click", closeSettings);
hudReset.addEventListener("click", () => change("hud", { key: "reset" }));
for (const input of hudInputs) {
    input.addEventListener("change", () => {
        const value = input.hasAttribute("data-hud-position") ? input.value : input.value === "true";
        change("hud", { key: input.name, value });
    });
}
micClickMode.addEventListener("change", () => change("mic_click_mode", micClickMode.value));
view.addEventListener("click", (event) => {
    if (event.target === view) closeSettings();
});

function setPlaybackField({ input, reading }, value) {
    input.value = value;
    if (reading) reading.value = input.value + "%";
}

for (const field of playbackFields) {
    const { input, reading, key, callback } = field;
    if (reading) input.addEventListener("input", () => { reading.value = input.value + "%"; });
    input.addEventListener("change", async () => {
        const value = reading ? Number(input.value) : input.value;
        const currentSession = session;
        input.disabled = true;
        try {
            const result = await post(callback, { kind: input.name, value });
            if (session === currentSession && data.playback) {
                if (result.ok) data.playback[key] = value;
                showError(result.ok ? undefined : result.error);
            }
        } catch {
            if (session === currentSession) showError("timeout");
        } finally {
            if (session === currentSession) {
                if (data.playback?.[key] !== undefined) setPlaybackField(field, data.playback[key]);
                input.disabled = false;
            }
        }
    });
}

document.addEventListener("keydown", (event) => {
    if (view.hidden || event.defaultPrevented) return;
    if (event.key === "Escape") {
        event.preventDefault();
        closeSettings();
    } else if (event.key === "Tab") {
        const focusable = [...view.querySelectorAll("button:not(:disabled):not([tabindex='-1']), input:not(:disabled), select:not(:disabled), summary")]
            .filter((node) => node.offsetParent);
        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if ((event.shiftKey && document.activeElement === first) || (!event.shiftKey && document.activeElement === last)) {
            event.preventDefault();
            (event.shiftKey ? last : first).focus();
        }
    }
});

function formatMuteDuration(seconds, labels) {
    if (!Number.isInteger(seconds) || seconds < 0) return "–";
    if (seconds === 0) return labels.unlimited;

    return [
        [Math.floor(seconds / 3600), labels.hour],
        [Math.floor(seconds / 60) % 60, labels.minute],
        [seconds % 60, labels.second]
    ].filter(([value]) => value > 0).map(([value, unit]) => value + " " + unit).join(" ");
}

function layoutHud() {
    const shared = rangeAnchor.dataset.position === muteAnchor.dataset.position;
    const anchor = shared ? muteAnchor : rangeAnchor;
    if (rangeHud.parentElement !== anchor) anchor.append(rangeHud);
    rangeAnchor.hidden = shared || rangeHud.hidden;
    muteAnchor.hidden = muteHud.hidden && (!shared || rangeHud.hidden);
}

function renderHudLabel(element, value) {
    const text = value || "";
    if (element.textContent !== text) element.textContent = text;
    element.hidden = !text;
}

function renderRangeHud({
    visible, position, label, distance, language, unit, voice_state: voiceState, voice_reason: voiceReason,
    radio, secondary_radio: secondaryRadio, radio_transmitting: radioTransmitting,
    secondary_transmitting: secondaryTransmitting, call
}) {
    const hasRange = typeof label === "string" && Number.isFinite(distance);
    if (hasRange) {
        const distanceText = new Intl.NumberFormat(language).format(distance) + " " + unit;
        if (rangeHudMode.textContent !== label) rangeHudMode.textContent = label;
        if (rangeHudDistance.textContent !== distanceText) rangeHudDistance.textContent = distanceText;
    }
    rangeHudReading.hidden = !hasRange;
    renderHudLabel(rangeHudStatus, voiceReason);
    rangeHudPrimary.hidden = !hasRange && !voiceReason;
    rangeHud.dataset.voiceState = voiceState || "idle";
    renderHudLabel(rangeHudRadio, radio);
    renderHudLabel(rangeHudSecondaryRadio, secondaryRadio);
    renderHudLabel(rangeHudCall, call);
    const hasConnection = Boolean(radio || secondaryRadio || call);
    rangeHudConnections.hidden = !hasConnection;
    rangeHudRadio.dataset.transmitting = String(radioTransmitting === true);
    rangeHudSecondaryRadio.dataset.transmitting = String(secondaryTransmitting === true);

    const nextPosition = position || "bottom-right";
    const hidden = visible === false || (!hasRange && !voiceReason && !hasConnection);
    if (rangeAnchor.dataset.position !== nextPosition || rangeHud.hidden !== hidden) {
        rangeAnchor.dataset.position = nextPosition;
        rangeHud.hidden = hidden;
        layoutHud();
    }
}

function renderMuteHud({ visible, position, duration, reason, labels }) {
    if (visible === true) {
        muteHudTitle.textContent = labels.title;
        muteDurationLabel.textContent = labels.duration;
        muteDuration.textContent = formatMuteDuration(duration, labels);
        muteReasonLabel.textContent = labels.reason;
        muteReason.textContent = reason || labels.no_reason;
    }
    muteAnchor.dataset.position = position || "top-center";
    muteHud.hidden = visible !== true;
    layoutHud();
}

let teamspeakBridge;
let teamspeakActive = false;

window.addEventListener("message", (event) => {
    if (!event.data) return;
    if (event.data.action === "sky_voice:teamspeak:discover") {
        teamspeakActive = event.data.active === true;
        monitorConnection = event.data.monitorConnection === true;
        if (teamspeakActive && !teamspeakBridge) {
            teamspeakBridge = import("./teamspeak.js").catch((error) => {
                teamspeakBridge = undefined;
                console.error("[sky_voice] Could not load the TeamSpeak bridge.", error);
            });
        }
        teamspeakBridge?.then((bridge) => bridge?.setActive(teamspeakActive));
    } else if (event.data.action === "sky_voice:settings") {
        render(event.data);
    } else if (event.data.action === "sky_voice:stationHint") {
        const { text, key } = event.data;
        stationHint.hidden = typeof text !== "string" || text.length === 0;
        if (!stationHint.hidden) {
            stationHint.dataset.key = String(key === true);
            stationHintKey.hidden = key !== true;
            stationHintText.textContent = text;
        }
    } else if (event.data.action === "sky_voice:rangeHud") {
        renderRangeHud(event.data);
    } else if (event.data.action === "sky_voice:muteHud") {
        renderMuteHud(event.data);
    } else if (event.data.action === "sky_voice:radioClick") {
        const { active, volume } = event.data;
        if (!Number.isFinite(volume) || volume <= 0 || volume > 1) return;
        const cue = active ? "start" : "end";
        const audio = clickAudio[cue] ??= new Audio(`audio/mic-click-${cue}.wav`);
        audio.volume = volume;
        audio.currentTime = 0;
        audio.play().catch(() => {});
    }
});

if (typeof GetParentResourceName === "function") {
    post("ready").catch(() => {});
}
