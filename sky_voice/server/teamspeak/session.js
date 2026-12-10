"use strict";

const { randomBytes, timingSafeEqual } = require("node:crypto");

const prefix = "sky_voice:ts3:";
const players = new Map();
const connections = new Map();
let settings;
let sweep;

function signal(event, ...args) {
    setImmediate(() => emit(prefix + event, ...args));
}

function live(session) {
    return players.get(session.src) === session;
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
    if (connections.get(session.id) === session) connections.delete(session.id);
    session.frame = null;
    session.revision += 1;
    signal("unlinked", session.src, session.lease, session.id);
    completePoll(session);
}

function close(session) {
    players.delete(session.src);
    unlink(session);
}

async function query(command, params) {
    const url = new URL(settings.virtualServer + "/" + command, settings.webQuery);
    if (params) url.search = new URLSearchParams(params);
    const response = await fetch(url, {
        headers: { "x-api-key": settings.apiKey },
        redirect: "error",
        signal: AbortSignal.timeout(2000)
    });
    if (!response.ok) throw new Error("TeamSpeak WebQuery returned " + response.status);
    const result = await response.json();
    if (Number(result.status?.code) !== 0) throw new Error("TeamSpeak WebQuery status " + result.status?.code);
    return result.body?.[0];
}

function validIdentity(body) {
    return Number.isInteger(body.id) && body.id > 0 && body.id < 65535
        && typeof body.uid === "string" && /^[A-Za-z0-9+/=]{20,64}$/.test(body.uid)
        && body.server === settings.serverUid;
}

async function pair(session, body, reply) {
    if (!validIdentity(body)) return reply(400, { error: "wrong_teamspeak_server" });
    if (session.uid && session.uid !== body.uid) return reply(401, { error: "teamspeak_identity_changed" });

    const proof = { id: body.id, uid: body.uid, nonce: randomBytes(16), expires: Date.now() + 15_000 };
    session.proof = proof;
    try {
        const client = await query("clientinfo", { clid: proof.id });
        if (!live(session)) return;
        if (client?.client_unique_identifier !== proof.uid || Number(client.client_type) !== 0) {
            return reply(401, { error: "teamspeak_identity_mismatch" });
        }
        await query("sendtextmessage", {
            targetmode: 1, target: proof.id, msg: "skyvoice-proof:" + proof.nonce.toString("hex")
        });
        reply(200);
    } catch (error) {
        console.warn("[sky_voice] TeamSpeak pairing challenge failed: " + error.message);
        reply(502, { error: "teamspeak_verification_failed" });
    }
}

async function prove(session, body, reply) {
    const proof = session.proof;
    session.proof = null;
    if (!proof || proof.expires < Date.now() || typeof body.proof !== "string"
        || !/^[0-9a-f]{32}$/.test(body.proof) || !timingSafeEqual(Buffer.from(body.proof, "hex"), proof.nonce)) {
        return reply(401, { error: "invalid_proof" });
    }

    try {
        const client = await query("clientinfo", { clid: proof.id });
        if (!live(session)) return;
        if (client?.client_unique_identifier !== proof.uid) return reply(401, { error: "teamspeak_identity_mismatch" });
        if (connections.has(proof.id) && connections.get(proof.id) !== session) {
            return reply(409, { error: "teamspeak_session_in_use" });
        }
        if (Number(client.cid) !== settings.channel) {
            const params = { clid: proof.id, cid: settings.channel };
            if (settings.password) params.cpw = settings.password;
            await query("clientmove", params);
        }
        if (!live(session)) return;
        if (connections.has(proof.id) && connections.get(proof.id) !== session) {
            return reply(409, { error: "teamspeak_session_in_use" });
        }

        if (session.id !== proof.id) unlink(session);
        session.id = proof.id;
        session.uid = proof.uid;
        session.status = undefined;
        session.online = true;
        connections.set(session.id, session);
        signal("linked", session.src, session.lease, session.id);
        reply(200, { channel: settings.channel });
    } catch (error) {
        console.warn("[sky_voice] TeamSpeak channel assignment failed: " + error.message);
        reply(502, { error: "teamspeak_channel_failed" });
    }
}

function poll(session, body, reply) {
    if (!validIdentity(body) || session.id !== body.id || session.uid !== body.uid || body.channel !== settings.channel) {
        return reply(401, { error: "invalid_session" });
    }

    if (!session.online) {
        if (connections.has(session.id)) return reply(409, { error: "teamspeak_session_in_use" });
        connections.set(session.id, session);
        session.online = true;
        session.status = undefined;
        signal("linked", session.src, session.lease, session.id);
    }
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

const handlers = { pair, prove, poll };
on(prefix + "request", async (src, lease, message) => {
    const session = players.get(src);
    const send = (id, status, result) => signal("reply", src, lease, JSON.stringify({ id, body: { status, ...result } }));
    let id = 0;
    try {
        const request = JSON.parse(message);
        id = Number.isSafeInteger(request?.id) && request.id > 0 ? request.id : 0;
        if (!session || session.lease !== lease) return send(id, 401, { error: "invalid_connection" });
        const body = request?.body;
        if (!id || body?.version !== 1 || typeof body.action !== "string" || !Object.hasOwn(handlers, body.action)) {
            return send(id, 400, { error: "invalid_protocol" });
        }
        if (session.poll) return send(id, 409, { error: "request_pending" });
        session.seen = Date.now();
        await handlers[body.action](session, body, (status, result) => {
            if (live(session)) send(id, status, result);
        });
    } catch {
        send(id, 400, { error: "invalid_request" });
    }
});

function values(value) {
    return Array.isArray(value) ? value : Object.values(value ?? {});
}

on(prefix + "frames", (frames) => {
    for (const [src, lease, id, targets, incoming, forced] of values(frames)) {
        const session = players.get(src);
        if (!session?.online || session.lease !== lease || session.id !== id) continue;

        const out = [];
        for (const target of values(targets)) {
            const peer = connections.get(target);
            if (peer?.online) out.push([target, peer.uid]);
        }
        const mix = [];
        for (const [sender, gain, pan, filter] of values(incoming)) {
            const peer = connections.get(sender);
            if (peer?.online) mix.push([sender, peer.uid, gain, pan, filter]);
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
    if (!settings?.serverUid) return;
    const previous = players.get(src);
    if (previous) close(previous);
    players.set(src, { src, lease, seen: Date.now(), frame: null, revision: 0 });
    signal("opened", src, lease, settings.serverUid);
});

on(prefix + "close", (src, lease) => {
    const session = players.get(src);
    if (session?.lease === lease) close(session);
});

on(prefix + "boot", async (serverAddress, channel) => {
    if (settings) return;
    try {
        const apiKey = GetConvar("sky_voice_ts3_query_key", "");
        const webQuery = new URL(GetConvar("sky_voice_ts3_query_url", ""));
        const virtualServer = GetConvarInt("sky_voice_ts3_virtual_server", 1);
        const password = GetConvar("sky_voice_ts3_channel_password", "");
        const loopback = webQuery.hostname === "127.0.0.1" || webQuery.hostname === "[::1]" || webQuery.hostname === "localhost";
        if (!(webQuery.protocol === "https:" || (webQuery.protocol === "http:" && loopback))
            || webQuery.href !== webQuery.origin + "/" || !apiKey || virtualServer < 1
            || typeof serverAddress !== "string" || !/^[a-zA-Z0-9.:[\]-]{1,253}$/.test(serverAddress)
            || !Number.isSafeInteger(channel) || channel < 1) {
            throw new Error("Set the TS3 address, gameplay channel and server-only WebQuery convars.");
        }
        settings = { apiKey, webQuery, virtualServer, channel, password };
        settings.serverUid = (await query("serverinfo"))?.virtualserver_unique_identifier;
        if (!settings.serverUid) throw new Error("WebQuery did not return the configured TeamSpeak server identity.");

        console.log("[sky_voice] TeamSpeak voice is ready.");
        signal("available", true);
        sweep = setInterval(() => {
            const now = Date.now();
            for (const session of players.values()) {
                const idle = now - session.seen;
                if (idle > 45_000) close(session);
                else if (session.online && idle > 2800) unlink(session);
            }
        }, 500);
    } catch (error) {
        console.error("[sky_voice] TeamSpeak voice unavailable: " + error.message);
    }
});

on("onResourceStop", (name) => {
    if (name !== GetCurrentResourceName()) return;
    clearInterval(sweep);
    for (const session of players.values()) close(session);
});
