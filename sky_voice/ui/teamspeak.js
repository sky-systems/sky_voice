"use strict";

(() => {
    if (typeof GetParentResourceName !== "function") return;

    const resource = GetParentResourceName();
    const bridge = "ws://127.0.0.1:30129/sky-voice";
    let active = false;
    let link;
    let sequence = 0;
    let retry;

    async function post(name, body) {
        const response = await fetch("https://" + resource + "/" + name, {
            method: "POST",
            body: JSON.stringify(body),
            headers: { "Content-Type": "application/json; charset=UTF-8" }
        });
        return response.ok && (await response.json()).ok;
    }

    async function relay(current, name, extra) {
        try {
            if (await post(name, { connection: current.id, ...extra })) return;
        } catch {
            // The close handler reopens the local connection.
        }
        current.socket.close();
    }

    function discover() {
        if (!active || link) return;
        let socket;
        try {
            socket = new WebSocket(bridge);
        } catch {
            retry = setTimeout(discover, 3500);
            return;
        }
        sequence = Math.max(Date.now(), sequence + 1);
        const current = { id: sequence, socket, ready: false };
        link = current;
        const deadline = setTimeout(() => socket.close(), 5500);

        socket.addEventListener("open", () => relay(current, "teamspeakProbe"));
        socket.addEventListener("message", ({ data }) => {
            if (current.ready && typeof data === "string" && data.length <= 2048) {
                relay(current, "teamspeakRequest", { request: data });
            }
        });
        socket.addEventListener("close", () => {
            clearTimeout(deadline);
            post("teamspeakDisconnect", { connection: current.id }).catch(() => {});
            if (link !== current) return;
            link = undefined;
            if (active) retry = setTimeout(discover, 3500);
        });

        current.start = (details) => {
            if (current.ready) return;
            clearTimeout(deadline);
            current.ready = true;
            socket.send(JSON.stringify(details));
        };
    }

    function setActive(next) {
        if (active === next) return;
        active = next;
        clearTimeout(retry);
        if (active) discover();
        else link?.socket.close();
    }

    window.addEventListener("message", ({ data }) => {
        switch (data?.action) {
            case "sky_voice:teamspeak:discover":
                setActive(data.active === true);
                break;
            case "sky_voice:teamspeak:bootstrap":
                if (active && link?.id === data.connection && link.socket.readyState === WebSocket.OPEN) {
                    link.start(data.details);
                }
                break;
            case "sky_voice:teamspeak:reply":
                if (active && link?.ready && link.id === data.connection && link.socket.readyState === WebSocket.OPEN) {
                    link.socket.send(data.payload);
                }
                break;
            case "sky_voice:teamspeak:radioHeld":
                if (active && link?.ready && link.socket.readyState === WebSocket.OPEN) {
                    link.socket.send(JSON.stringify({ radioHeld: data.active === true }));
                }
                break;
        }
    });
    window.addEventListener("pagehide", () => setActive(false));
})();
