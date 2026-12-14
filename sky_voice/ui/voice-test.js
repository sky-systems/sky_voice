"use strict";

(() => {
    const panel = document.getElementById("voice-test");
    const players = document.getElementById("test-players");
    const section = document.getElementById("test-section");
    const fields = document.getElementById("test-fields");
    const actions = document.getElementById("test-actions");
    const close = document.getElementById("test-close");
    const refresh = document.getElementById("test-refresh");
    const feedback = document.getElementById("test-feedback");
    const selected = new Set();
    let copy;
    let options;
    let session = 0;
    let busy = false;

    const asList = (items) => Object.values(items || {});
    const text = (key) => copy.labels[key];
    const errorText = (key) => copy.errors[key] || copy.errors.invalid_setting;

    function showFeedback(message) {
        feedback.textContent = message || "";
        feedback.hidden = !message;
    }

    function showPlayers(list) {
        const replacement = document.createDocumentFragment();
        const visible = new Set();
        for (const player of asList(list)) {
            visible.add(player.id);
            const label = document.createElement("label");
            label.className = "test-player";
            const input = document.createElement("input");
            input.type = "checkbox";
            input.checked = selected.has(player.id);
            input.addEventListener("change", () => {
                if (input.checked) selected.add(player.id);
                else selected.delete(player.id);
            });
            const name = document.createElement("span");
            name.textContent = `${player.name || "?"} · #${player.id}`;
            const state = player.state;
            const status = document.createElement("small");
            status.textContent = state ? [
                `${state.distance} m`,
                `${text("bucket")} ${player.bucket ?? "–"}`,
                state.radio ? `${text("primary")} ${state.radio}` : "",
                state.secondary_radio ? `${text("secondary")} ${state.secondary_radio}` : "",
                state.call ? `${text("call")} ${state.call}` : "",
                state.muted ? text("muted") : "",
                player.indoors ? text("indoors") : ""
            ].filter(Boolean).join(" · ") : copy.errors.not_ready;
            label.append(input, name, status);
            replacement.append(label);
        }
        for (const id of selected) if (!visible.has(id)) selected.delete(id);
        players.replaceChildren(replacement);
        if (!visible.size) players.textContent = text("noPlayers");
    }

    function addField(key, label, value, choices, step = "any") {
        const row = document.createElement("div");
        row.className = "setting-row test-field";
        const caption = document.createElement("label");
        const input = document.createElement(choices ? "select" : "input");
        input.id = `voice-test-${key}`;
        input.name = key;
        input.className = "test-input";
        caption.htmlFor = input.id;
        caption.textContent = text(label);
        if (choices) {
            for (const [option, wording] of choices) input.add(new Option(wording, option));
        } else {
            input.type = typeof value === "number" ? "number" : "text";
            input.step = step;
            input.maxLength = 160;
            input.value = value;
        }
        row.append(caption, input);
        fields.append(row);
        return input;
    }

    function addButton(label, action, values = {}, channel = false) {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "small-action";
        button.textContent = label;
        button.addEventListener("click", () => {
            if (!channel && selected.size === 0) return showFeedback(text("selectPlayers"));
            const settings = { action, targets: Array.from(selected), ...values };
            for (const input of fields.querySelectorAll("input, select")) {
                if (values[input.name] !== undefined) continue;
                if (input.value !== "") settings[input.name] = input.type === "number" ? input.valueAsNumber : input.value;
            }
            request(settings);
        });
        actions.append(button);
    }

    function toggle(label, action) {
        addButton(`${text(label)} · ${copy.state.enabled}`, action, { enabled: true });
        addButton(`${text(label)} · ${copy.state.disabled}`, action, { enabled: false });
    }

    function playback(action) {
        if (!options.modes) return;
        const mode = addField("mode", "channelMode", "", [
            ["default", text("defaultMode")], ["non-spatial", text("nonSpatial")], ["spatial", text("spatial")]
        ]);
        const distance = addField("distance", "distance", 25);
        const showDistance = () => { distance.closest(".setting-row").hidden = mode.value !== "spatial"; };
        mode.addEventListener("change", showDistance);
        showDistance();
        addButton(text("applyMode"), action, {}, true);
    }

    function showControls() {
        fields.replaceChildren();
        actions.replaceChildren();
        if (!options) return;
        switch (section.value) {
            case "radio":
                addField("slot", "slot", "", [["radio", text("primary")], ["secondary_radio", text("secondary")]]);
                addField("channel", "frequency", 101);
                addButton(text("assign"), "radio");
                addButton(text("leave"), "radio", { leave: true });
                playback("radio_mode");
                if (options.speakers) toggle("speaker", "radio_speaker");
                break;
            case "call":
                addField("channel", "callId", 1, null, "1");
                addButton(text("connect"), "call");
                addButton(text("endCall"), "call", { leave: true });
                playback("call_mode");
                if (options.speakers) toggle("speaker", "call_speaker");
                toggle("callMute", "call_mute");
                break;
            case "proximity":
                addField("distance", "distance", 5);
                addButton(text("applyRange"), "proximity", { enabled: true });
                addButton(text("resetRange"), "proximity", { enabled: false });
                addField("bucket", "bucket", 0, null, "1");
                addButton(text("moveBucket"), "bucket");
                break;
            case "megaphone": {
                const selection = addField("selection", "source", "", [
                    ["profile", text("profile")], ["distance", text("distance")], ["station", text("station")]
                ]);
                const sources = {
                    profile: addField("profile", "profile", "", asList(options.profiles).map(name => [name, name])),
                    distance: addField("distance", "distance", 35),
                    station: addField("station", "station", "", asList(options.stations).map(name => [name, name]))
                };
                const showSource = () => {
                    for (const [key, input] of Object.entries(sources)) {
                        input.closest(".setting-row").hidden = selection.value !== key;
                    }
                };
                selection.addEventListener("change", showSource);
                showSource();
                toggle("megaphone", "megaphone");
                break;
            }
            case "filters": {
                const routes = asList(options.filter_routes);
                const presets = asList(options.filters);
                addField("route", "filterRoute", "", routes.map(route => [route, text("route_" + route)]));
                addField("preset", "filter", "", presets.map(preset => [preset, preset]));
                addButton(text("applyFilter"), "filter");
                addButton(text("clearFilter"), "filter", { preset: "default" });
                break;
            }
            case "moderation":
                addField("seconds", "duration", 10, null, "1");
                addField("reason", "reason", "");
                addButton(text("mute"), "mute", { enabled: true });
                addButton(text("unmute"), "mute", { enabled: false });
                break;
        }
    }

    function setBusy(value) {
        busy = value;
        panel.setAttribute("aria-busy", String(value));
        refresh.disabled = value;
        for (const control of actions.querySelectorAll("button")) control.disabled = value;
    }

    async function request(settings) {
        if (busy) return;
        const opening = session;
        showFeedback();
        setBusy(true);
        try {
            const response = await post("voiceTest", settings);
            if (opening !== session) return;
            if (!response.ok) return showFeedback(errorText(response.error));
            const previousOptions = options;
            options = response.options;
            showPlayers(response.players);
            if (JSON.stringify(previousOptions) !== JSON.stringify(options)) {
                const current = section.value;
                const tabs = ["radio", "call", "proximity", "moderation"];
                if (options.megaphone) tabs.splice(3, 0, "megaphone");
                if (options.filters) tabs.splice(tabs.length - 1, 0, "filters");
                section.replaceChildren(...tabs.map(name => new Option(text(name), name)));
                if (tabs.includes(current)) section.value = current;
                showControls();
            }
            const errors = asList(response.results).filter(result => !result.ok);
            if (errors.length) {
                showFeedback(errors.map(result => `${result.id ? "#" + result.id + " · " : ""}${errorText(result.error)}`).join("\n"));
            } else if (settings.action !== "list") showFeedback(text("done"));
        } catch {
            if (opening === session) showFeedback(errorText("timeout"));
        } finally {
            if (opening === session) setBusy(false);
        }
    }

    const closePanel = () => post("closeVoiceTest").catch(() => {});
    close.addEventListener("click", closePanel);
    refresh.addEventListener("click", () => request({ action: "list" }));
    section.addEventListener("change", showControls);
    document.addEventListener("keydown", (event) => {
        if (!panel.hidden && event.key === "Escape") {
            event.preventDefault();
            closePanel();
        }
    });

    window.addEventListener("message", ({ data }) => {
        if (data?.action !== "sky_voice:voiceTest") return;
        session += 1;
        panel.hidden = !data.open;
        if (!data.open) return;
        copy = data;
        options = undefined;
        panel.dir = data.language === "ar" ? "rtl" : "ltr";
        selected.clear();
        players.replaceChildren();
        section.replaceChildren();
        showControls();
        document.getElementById("test-title").textContent = text("title");
        document.getElementById("test-players-title").textContent = text("participants");
        document.getElementById("test-section-title").textContent = text("section");
        refresh.textContent = text("refresh");
        close.setAttribute("aria-label", data.close);
        close.focus();
        setBusy(false);
        request({ action: "list" });
    });
})();
