"use strict";

const { randomBytes } = require("node:crypto");

const prefix = "sky_voice:ts3:";
const players = new Map();
const uidPattern = /^[A-Za-z0-9+/=]{20,64}$/;
let settings;
let sweep;

function signal(event, ...args) {
    setImmediate(() => emit(prefix + event, ...args));
}

function completePoll(session) {
    const pending = session.poll;
    if (!pending) return;
    session.poll = null;
    clearTimeout(pending.timer);
    pending.reply(200, { frame: session.frame, revision: session.revision });
}

function unlink(session) {
    if (!session.online) return;
    session.online = false;
    session.frame = null;
    session.revision += 1;
    signal("unlinked", session.src, session.lease, session.id);
    completePoll(session);
}

function close(session) {
    players.delete(session.src);
    unlink(session);
}

function link(session, body, reply) {
    if (body.server !== settings.serverUid || body.channel !== settings.channel
        || !Number.isInteger(body.id) || body.id < 1 || body.id >= 65535
        || typeof body.uid !== "string" || !uidPattern.test(body.uid)) {
        return reply(400, { error: "invalid_teamspeak_client" });
    }
    if (session.online && (session.id !== body.id || session.uid !== body.uid)) unlink(session);
    if (!session.online) {
        session.id = body.id;
        session.uid = body.uid;
        session.status = undefined;
        session.online = true;
        signal("linked", session.src, session.lease, session.id);
    }
    reply(200);
}

function leave(session, _body, reply) {
    unlink(session);
    reply(200);
}

function poll(session, body, reply) {
    if (!session.online) return reply(409, { error: "teamspeak_offline" });
    if (Array.isArray(body.status) && body.status.length === 3 && body.status.every((value) => typeof value === "boolean")) {
        const status = body.status.join(",");
        if (session.status !== status) {
            session.status = status;
            signal("status", session.src, session.lease, session.id, ...body.status);
        }
    }

    if (body.revision !== session.revision) {
        return reply(200, { frame: session.frame, revision: session.revision });
    }
    session.poll = { reply, timer: setTimeout(() => completePoll(session), 650) };
}

const handlers = { link, leave, poll };
on(prefix + "request", (src, lease, message) => {
    const session = players.get(src);
    const send = (id, status, result) => signal("reply", src, lease, JSON.stringify({ id, body: { status, ...result } }));
    let id = 0;
    try {
        const request = JSON.parse(message);
        id = Number.isSafeInteger(request?.id) && request.id > 0 ? request.id : 0;
        if (!session || session.lease !== lease) return send(id, 401, { error: "invalid_connection" });
        const body = request?.body;
        if (!id || body?.version !== 2 || typeof body.action !== "string" || !Object.hasOwn(handlers, body.action)) {
            return send(id, 400, { error: "invalid_protocol" });
        }
        if (session.poll) return send(id, 409, { error: "request_pending" });
        session.seen = Date.now();
        handlers[body.action](session, body, (status, result) => {
            if (players.get(src) === session) send(id, status, result);
        });
    } catch {
        send(id, 400, { error: "invalid_request" });
    }
});

function values(value) {
    return Array.isArray(value) ? value : Object.values(value ?? {});
}

on(prefix + "frames", (frames) => {
    for (const [src, lease, targets, incoming, forced] of values(frames)) {
        const session = players.get(src);
        if (!session?.online || session.lease !== lease) continue;

        const out = [];
        for (const target of values(targets)) {
            const peer = players.get(target);
            if (peer?.online) out.push([peer.id, peer.uid, peer.marker]);
        }
        const mix = [];
        for (const [sender, gain, pan, filter] of values(incoming)) {
            const peer = players.get(sender);
            if (peer?.online) mix.push([peer.id, peer.uid, peer.marker, gain, pan, filter]);
        }
        const frame = { targets: out, mix, force: forced === true };
        const key = JSON.stringify(frame);
        if (session.key === key && session.frame) continue;
        session.key = key;
        session.frame = frame;
        session.revision += 1;
        completePoll(session);
    }
});

on(prefix + "open", (src, lease) => {
    if (!settings) return;
    const previous = players.get(src);
    if (previous) close(previous);
    const marker = randomBytes(16).toString("hex");
    players.set(src, { src, lease, marker, seen: Date.now(), frame: null, revision: 0 });
    signal("opened", src, lease, settings.password, marker, randomBytes(6).toString("hex"));
});

on(prefix + "close", (src, lease) => {
    const session = players.get(src);
    if (session?.lease === lease) close(session);
});

on(prefix + "boot", (serverUid, channel, serverAddress) => {
    if (settings) return;
    if (typeof serverUid !== "string" || !uidPattern.test(serverUid) || !Number.isSafeInteger(channel) || channel < 1
        || typeof serverAddress !== "string" || !/^[a-zA-Z0-9.:[\]-]{0,253}$/.test(serverAddress)) {
        console.error("[sky_voice] Set Config.TeamSpeak.ServerUid and ChannelId. ServerAddress is optional.");
        return;
    }
    const password = GetConvar("sky_voice_ts3_channel_password", "");
    settings = { serverUid, channel, password };
    console.log("[sky_voice] TeamSpeak voice is ready.");
    signal("available", true);
    sweep = setInterval(() => {
        const now = Date.now();
        for (const session of players.values()) {
            if (session.online && now - session.seen > 2800) unlink(session);
        }
    }, 500);
});

on("onResourceStop", (name) => {
    if (name !== GetCurrentResourceName()) return;
    clearInterval(sweep);
    for (const session of players.values()) close(session);
});
