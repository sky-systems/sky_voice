"use strict";

(() => {
    if (typeof GetParentResourceName !== "function") return;

    const resource = GetParentResourceName();
    const bridge = "ws://127.0.0.1:30129/sky-voice";
    let active = false;
    let socket;
    let retry;
    let deadline;

    function clearTimeouts() {
        clearTimeout(retry);
        clearTimeout(deadline);
    }

    function discover() {
        if (!active || socket) return;
        let connection;
        try {
            connection = new WebSocket(bridge);
        } catch {
            retry = setTimeout(discover, 3500);
            return;
        }
        socket = connection;
        let delivered = false;
        deadline = setTimeout(() => connection.close(), 5500);
        connection.addEventListener("open", async () => {
            try {
                const response = await fetch("https://" + resource + "/teamspeakProbe", {
                    method: "POST",
                    body: "{}",
                    headers: { "Content-Type": "application/json; charset=UTF-8" }
                });
                if (!response.ok || !(await response.json()).ok) connection.close();
            } catch {
                connection.close();
            }
        });
        connection.addEventListener("message", ({ data }) => {
            delivered = data === '{"ok":true}';
            connection.close();
        });
        connection.addEventListener("close", () => {
            if (socket !== connection) return;
            socket = undefined;
            clearTimeout(deadline);
            if (active) retry = setTimeout(discover, delivered ? 15000 : 3500);
        });
    }

    function setActive(next) {
        if (active === next) return;
        active = next;
        clearTimeouts();
        if (active) discover();
        else if (socket) {
            socket.close();
            socket = undefined;
        }
    }

    window.addEventListener("message", ({ data }) => {
        if (data?.action === "sky_voice:teamspeak:discover") {
            setActive(data.active === true);
        } else if (data?.action === "sky_voice:teamspeak:bootstrap"
            && active && socket?.readyState === WebSocket.OPEN) {
            socket.send(JSON.stringify(data.details));
        }
    });
    window.addEventListener("pagehide", () => setActive(false));
})();
