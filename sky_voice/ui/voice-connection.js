"use strict";

(() => {
    const view = document.getElementById("voice-connection");
    const panel = view.querySelector(".voice-connection-panel");
    const details = document.getElementById("voice-connection-details");
    const title = document.getElementById("voice-connection-title");
    const description = document.getElementById("voice-connection-description");
    const tips = document.getElementById("voice-connection-tips");
    const help = document.getElementById("voice-connection-help");
    const info = document.getElementById("voice-connection-info");
    const infoLabel = info.querySelector("dt");
    const infoValue = info.querySelector("bdi");
    const lockHint = document.getElementById("voice-connection-lock");
    const lockText = lockHint.querySelector("span");
    const colors = {
        Panel: "panel", Text: "text", Muted: "muted",
        Border: "border", Accent: "accent", Backdrop: "backdrop"
    };
    const dimensions = { Width: "width", FullscreenWidth: "fullscreen-width", Offset: "offset", Radius: "radius" };

    function setText(element, text) {
        element.textContent = typeof text === "string" ? text : "";
        element.hidden = !element.textContent;
    }

    window.addEventListener("message", ({ data }) => {
        if (data?.action !== "sky_voice:voiceConnection") return;
        view.hidden = data.open !== true;
        if (view.hidden) return;

        view.dataset.mode = data.mode === "fullscreen" ? "fullscreen" : "floating";
        view.dataset.position = data.position || "bottom-center";
        panel.lang = data.language || "en";
        panel.dir = panel.lang === "ar" ? "rtl" : "ltr";
        for (const [key, name] of Object.entries(colors)) {
            const value = data.style?.[key];
            view.style.setProperty("--voice-connection-" + name, typeof value === "string" && CSS.supports("color", value) ? value : "");
        }
        for (const [key, name] of Object.entries(dimensions)) {
            const value = data.style?.[key];
            view.style.setProperty("--voice-connection-" + name, Number.isFinite(value) && value >= 0 ? value + "vh" : "");
        }

        setText(title, data.title);
        setText(description, data.description);
        setText(help, data.help);
        setText(lockText, data.lockHint);
        lockHint.hidden = lockText.hidden;
        setText(infoLabel, data.info?.label);
        setText(infoValue, data.info?.value);
        info.dataset.kind = data.info?.kind === "address" ? "address" : "channel";
        infoValue.dir = info.dataset.kind === "address" ? "ltr" : "auto";
        info.hidden = infoLabel.hidden || infoValue.hidden;

        const steps = [];
        for (const step of Array.isArray(data.tips) ? data.tips : []) {
            if (typeof step !== "string" || !step.trim()) continue;
            const item = document.createElement("li");
            item.textContent = step;
            steps.push(item);
        }
        tips.replaceChildren(...steps);
        tips.hidden = steps.length === 0;
        details.hidden = tips.hidden && info.hidden && help.hidden;
        if (view.dataset.mode === "fullscreen" && typeof GetParentResourceName === "function") {
            post("voiceConnectionShown", { revision: data.revision }).catch(() => {});
        }
    });
})();
