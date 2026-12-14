"use strict";

(() => {
    const byId = id => document.getElementById(id);
    const panel = byId("voice-management");
    const layout = panel.querySelector(".admin-layout");
    const map = createVoiceManagementMap(selectPlayer);
    const list = byId("admin-players");
    const refresh = byId("admin-refresh");
    const search = byId("admin-search");
    const form = byId("admin-mute-form");
    const duration = byId("admin-mute-duration");
    const reason = byId("admin-mute-reason");
    const mute = byId("admin-mute");
    const unmute = byId("admin-unmute");
    const result = byId("admin-result");
    const mapPanel = byId("admin-map-panel");
    const mapSelection = byId("admin-map-selection");

    const showTowers = byId("admin-show-towers");
    const towerToggle = byId("admin-towers-toggle");

    let labels, errors, active, selected, session = 0;
    let players = [], towers = [], canMute = false, busy = false;

    const currentPlayer = () => players.find(player => player.id === selected);

    const playerName = player => player.name + " · #" + player.id;

    function feedback(message) {
        result.textContent = message || "";
        result.hidden = !message;
    }

    function updateMap(fit = false) {
        if (mapPanel.hidden) return;
        const player = currentPlayer();
        map.update(players, towers, player, fit);
        mapSelection.textContent = player && Number.isFinite(player.x) && Number.isFinite(player.y)
            ? "#" + player.id + " · " + labels.bucket + " " + player.bucket + " · " + player.x + ", " + player.y
            : (towers.length && showTowers.checked ? labels.legends : labels.player_legend);
    }

    function showSelected(fit = false) {
        const player = currentPlayer();
        form.hidden = !player || !canMute;
        byId("admin-selected").textContent = player ? playerName(player) : "";
        const currentReason = byId("admin-current-reason");
        currentReason.hidden = !player?.moderated || !player.reason;
        currentReason.textContent = currentReason.hidden ? "" : labels.reason + " · " + player.reason;
        unmute.hidden = !player?.moderated;
        mute.textContent = player?.moderated ? labels.update_mute : labels.mute;
        for (const node of list.querySelectorAll("button")) {
            node.setAttribute("aria-pressed", String(Number(node.dataset.player) === selected));
        }
        updateMap(fit);
    }

    function renderPlayers(fit = false) {
        if (selected !== undefined && !currentPlayer()) selected = undefined;
        const lookup = search.value.trim().toLocaleLowerCase();
        const matched = players.filter(player => playerName(player).toLocaleLowerCase().includes(lookup));
        const nodes = document.createDocumentFragment();
        for (const player of matched) {
            const row = document.createElement("button");
            const name = document.createElement("span");
            name.className = "admin-player-name";
            name.textContent = player.name;
            name.title = player.name;
            const id = document.createElement("span");
            id.className = "admin-player-id";
            id.textContent = "#" + player.id;
            name.append(id);
            const status = document.createElement("small");
            status.className = "admin-player-status";
            if (player.moderated) {
                status.textContent = labels.muted + (player.remaining == null ? "" : " · " + player.remaining + " s");
                if (player.reason) status.title = player.reason;
            } else if (player.dead) status.textContent = labels.dead;
            else if (player.muted) status.textContent = labels.muted;
            else if (Number.isFinite(player.distance)) status.textContent = player.distance + " m";
            else if (!player.ready) status.textContent = labels.waiting;
            row.type = "button";
            row.className = "admin-player";
            row.dataset.player = player.id;
            row.append(name, status);
            nodes.append(row);
        }
        list.replaceChildren(nodes);
        list.dataset.empty = String(!matched.length);
        if (!matched.length) list.textContent = labels.empty;
        showSelected(fit);
    }

    function setBusy(value) {
        busy = value;
        panel.setAttribute("aria-busy", String(value));
        refresh.disabled = value;
        mute.disabled = unmute.disabled = value;
    }

    async function request(settings) {
        if (!active || busy) return;
        const requestSession = session;
        feedback();
        setBusy(true);
        try {
            const response = await post("voiceManagement", settings);
            if (session !== requestSession) return;
            if (!response.ok) {
                if (settings.action === "list" && !players.length) {
                    list.dataset.empty = "true";
                    list.textContent = labels.empty;
                }
                return feedback(errors[response.error] || errors.invalid_setting);
            }
            const initialList = settings.action === "list" && !players.length && !towers.length;
            const previousConnection = currentPlayer()?.connection;
            players = Object.values(response.players || {});
            if (previousConnection !== undefined && currentPlayer()?.connection !== previousConnection) {
                selected = undefined;
            }
            if (settings.action === "list") {
                towers = Object.values(response.towers || {});
                towerToggle.hidden = !towers.length;
                canMute = response.can_mute === true;
            }
            renderPlayers(initialList);
            if (settings.action === "mute") feedback(labels.updated);
        } catch {
            if (session === requestSession) feedback(errors.timeout);
        } finally {
            if (session === requestSession) setBusy(false);
        }
    }

    refresh.addEventListener("click", () => request({ action: "list" }));
    search.addEventListener("input", () => renderPlayers());
    showTowers.addEventListener("change", () => updateMap());
    function selectPlayer(id, center = false) {
        if (selected !== id) {
            selected = id;
            reason.value = "";
            duration.value = "900";
            feedback();
        }
        showSelected();
        if (center) map.focus(currentPlayer());
    }

    list.addEventListener("click", event => {
        const row = event.target.closest("[data-player]");
        if (row) selectPlayer(Number(row.dataset.player), true);
    });
    form.addEventListener("submit", event => {
        event.preventDefault();
        const player = currentPlayer();
        if (!player) return;
        request({
            action: "mute", player: selected, connection: player.connection,
            enabled: true, seconds: duration.valueAsNumber, reason: reason.value
        });
    });
    unmute.addEventListener("click", () => {
        const player = currentPlayer();
        if (player?.moderated) request({ action: "mute", player: selected, connection: player.connection, enabled: false });
    });

    window.addEventListener("sky_voice:managementPane", ({ detail }) => {
        if (!detail.active) {
            if (active) {
                active = false;
                map.close();
                session += 1;
                players = [];
                towers = [];
                canMute = false;
                selected = undefined;
                search.value = "";
                reason.value = "";
                duration.value = "900";
                list.replaceChildren();
                setBusy(false);
            }
            return;
        }
        if (active) return;
        active = true;
        labels = detail.labels;
        errors = detail.errors;
        for (const node of panel.querySelectorAll("[data-management]")) node.textContent = labels[node.dataset.management];
        for (const node of panel.querySelectorAll("[data-management-aria]")) {
            node.setAttribute("aria-label", labels[node.dataset.managementAria]);
        }
        search.placeholder = labels.search;
        layout.dataset.map = String(Boolean(detail.map));
        mapPanel.hidden = !detail.map;
        towerToggle.hidden = true;
        showTowers.checked = true;
        if (detail.map) {
            mapSelection.textContent = "";
            map.open();
        }
        form.hidden = true;
        list.dataset.empty = "true";
        list.textContent = labels.loading;
        request({ action: "list" });
    });
})();
