"use strict";

const http = require("node:http");
const { randomBytes, timingSafeEqual } = require("node:crypto");

const prefix = "sky_voice:ts3:";
const tickets = new Map();
const proofs = new Map();
const sessions = new Map();
const players = new Map();
const connections = new Map();
const ticketLifetime = 120_000;
const proofLifetime = 15_000;
const sessionLifetime = 45_000;
let gateway;
let sweep;
let settings;

function signal(event, ...args) {
    setImmediate(() => emit(prefix + event, ...args));
}

function secret(bytes) {
    return randomBytes(bytes).toString("hex");
}

function sameSecret(received, expected) {
    return typeof received === "string" && received.length === expected.length
        && Buffer.byteLength(received) === expected.length
        && timingSafeEqual(Buffer.from(received), Buffer.from(expected));
}

function reply(res, status, body) {
    if (res.destroyed || res.writableEnded) return;
    res.writeHead(status, { "Content-Type": "application/json", "Cache-Control": "no-store" });
    res.end(JSON.stringify(body));
}

function completePoll(session) {
    const waiting = session.pending;
    if (!waiting) return;
    session.pending = null;
    clearTimeout(waiting.timer);
    reply(waiting.res, 200, { frame: session.frame, revision: session.revision });
}

function unlink(session, forget) {
    if (session.online) {
        session.online = false;
        session.frame = null;
        session.revision += 1;
        signal("unlinked", session.src, session.lease, session.id);
    }
    completePoll(session);
    if (!forget) return;
    sessions.delete(session.token);
    if (players.get(session.src) === session) players.delete(session.src);
    if (connections.get(session.id) === session) connections.delete(session.id);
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

async function beginPair(body, res) {
    if (!validIdentity(body)) return reply(res, 400, { error: "wrong_teamspeak_server" });
    const resume = typeof body.token === "string" && sessions.get(body.token);
    const ticket = typeof body.code === "string" && tickets.get(body.code);
    const link = resume || ticket;
    if (!link || link.expires < Date.now() || link.pendingProof || (resume && link.uid !== body.uid)) {
        return reply(res, 401, { error: "invalid_link" });
    }
    const challenge = {
        key: secret(16), nonce: secret(16), link, resume: Boolean(resume),
        expires: Date.now() + proofLifetime, id: body.id, uid: body.uid
    };
    link.pendingProof = challenge;
    proofs.set(challenge.key, challenge);

    try {
        const client = await query("clientinfo", { clid: body.id });
        if (client?.client_unique_identifier !== body.uid || Number(client.client_type) !== 0) {
            throw new Error("TeamSpeak identity mismatch");
        }
        await query("sendtextmessage", { targetmode: 1, target: body.id, msg: "skyvoice-proof:" + challenge.nonce });
        if (!proofs.has(challenge.key) || challenge.expires < Date.now()) {
            return reply(res, 401, { error: "invalid_link" });
        }
        reply(res, 200, { challenge: challenge.key });
    } catch (error) {
        expireProof(challenge);
        console.warn("[sky_voice] TeamSpeak pairing challenge failed: " + error.message);
        reply(res, 502, { error: "teamspeak_verification_failed" });
    }
}

function expireProof(proof) {
    proofs.delete(proof.key);
    if (proof.link.pendingProof === proof) proof.link.pendingProof = null;
}

async function finishPair(body, res) {
    const proof = typeof body.challenge === "string" && proofs.get(body.challenge);
    if (!proof || proof.busy || proof.expires < Date.now() || !sameSecret(body.proof, proof.nonce)) {
        return reply(res, 401, { error: "invalid_proof" });
    }

    proof.busy = true;
    const link = proof.link;
    const existing = connections.get(proof.id);
    if (existing && (existing.src !== link.src || existing.lease !== link.lease)) {
        expireProof(proof);
        return reply(res, 409, { error: "teamspeak_session_in_use" });
    }
    try {
        const client = await query("clientinfo", { clid: proof.id });
        if (client?.client_unique_identifier !== proof.uid) throw new Error("TeamSpeak identity changed");
        if (Number(client.cid) !== settings.channel) {
            await query("clientmove", { clid: proof.id, cid: settings.channel });
        }
        if (proofs.get(proof.key) !== proof || link.expires < Date.now() || res.destroyed) {
            expireProof(proof);
            return reply(res, 401, { error: "invalid_link" });
        }
        const occupied = connections.get(proof.id);
        if (occupied && (occupied.src !== link.src || occupied.lease !== link.lease)) {
            expireProof(proof);
            return reply(res, 409, { error: "teamspeak_session_in_use" });
        }

        expireProof(proof);
        if (!proof.resume) tickets.delete(link.code);
        const previous = players.get(link.src);
        if (previous) unlink(previous, true);
        const session = {
            token: secret(24), src: link.src, lease: link.lease, id: proof.id, uid: proof.uid,
            expires: Date.now() + sessionLifetime, seen: Date.now(), frame: null, revision: 0, online: true
        };
        sessions.set(session.token, session);
        players.set(session.src, session);
        connections.set(session.id, session);
        signal("linked", session.src, session.lease, session.id);
        reply(res, 200, { token: session.token, channel: settings.channel, voiceActivation: settings.voiceActivation });
    } catch (error) {
        expireProof(proof);
        console.warn("[sky_voice] TeamSpeak channel assignment failed: " + error.message);
        reply(res, 502, { error: "teamspeak_verification_failed" });
    }
}

function poll(body, res) {
    const session = typeof body.token === "string" && sessions.get(body.token);
    if (!session || session.expires < Date.now() || !validIdentity(body)
        || session.id !== body.id || session.uid !== body.uid || body.channel !== settings.channel) {
        return reply(res, 401, { error: "invalid_session" });
    }
    if (session.pending) return reply(res, 409, { error: "poll_pending" });

    const now = Date.now();
    session.seen = now;
    session.expires = now + sessionLifetime;
    if (!session.online) {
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
        return reply(res, 200, { frame: session.frame, revision: session.revision });
    }
    const timer = setTimeout(() => completePoll(session), 650);
    session.pending = { res, timer };
    res.on("close", () => {
        if (session.pending?.res === res) {
            clearTimeout(timer);
            session.pending = null;
        }
    });
}

function leave(body, res) {
    const session = typeof body.token === "string" && sessions.get(body.token);
    if (session) unlink(session, true);
    reply(res, 200, { ok: true });
}

const handlers = { pair: beginPair, prove: finishPair, poll, leave };
function request(req, res) {
    if (req.method !== "POST" || req.url !== "/sky-voice/v1/session") {
        return reply(res, 404, { error: "not_found" });
    }
    if (Number(req.headers["content-length"]) > 2048) return reply(res, 413, { error: "too_large" });
    let count = 0;
    const chunks = [];
    req.on("data", (chunk) => {
        count += chunk.length;
        if (count > 2048) req.destroy();
        else chunks.push(chunk);
    });
    req.on("error", () => res.destroy());
    req.on("end", async () => {
        try {
            const body = JSON.parse(Buffer.concat(chunks).toString("utf8"));
            if (!body || body.version !== 1 || !Object.hasOwn(handlers, body.action)) {
                return reply(res, 400, { error: "invalid_protocol" });
            }
            await handlers[body.action](body, res);
        } catch {
            reply(res, 400, { error: "invalid_request" });
        }
    });
}

function values(value) {
    return Array.isArray(value) ? value : Object.values(value ?? {});
}

on(prefix + "frames", (frames) => {
    for (const [src, lease, id, targets, incoming, forced, activation] of values(frames)) {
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
        const frame = { targets: out, mix, force: forced === true, voiceActivation: activation === true };
        const key = JSON.stringify(frame);
        if (session.key === key && session.frame) continue;
        session.key = key;
        session.frame = frame;
        session.revision += 1;
        completePoll(session);
    }
});

on(prefix + "issue", (src, lease) => {
    if (!gateway?.listening) return;
    for (const [code, ticket] of tickets) {
        if (ticket.src !== src) continue;
        if (ticket.pendingProof) expireProof(ticket.pendingProof);
        tickets.delete(code);
    }
    const code = secret(10);
    tickets.set(code, { src, lease, code, expires: Date.now() + ticketLifetime });
    signal("linkCode", src, lease, code, settings.serverUid);
});

on(prefix + "drop", (src, lease) => {
    for (const [code, ticket] of tickets) {
        if (ticket.src !== src || ticket.lease !== lease) continue;
        if (ticket.pendingProof) expireProof(ticket.pendingProof);
        tickets.delete(code);
    }
    const session = players.get(src);
    if (session?.lease === lease) {
        if (session.pendingProof) expireProof(session.pendingProof);
        unlink(session, true);
    }
});

on(prefix + "boot", async (publicEndpoint, serverAddress, channel, voiceActivation) => {
    if (gateway || settings) return;
    try {
        const apiKey = GetConvar("sky_voice_ts3_query_key", "");
        const webQuery = new URL(GetConvar("sky_voice_ts3_query_url", ""));
        const endpoint = new URL(publicEndpoint);
        const virtualServer = GetConvarInt("sky_voice_ts3_virtual_server", 1);
        const port = GetConvarInt("sky_voice_ts3_port", 30128);
        const loopback = webQuery.hostname === "127.0.0.1" || webQuery.hostname === "[::1]";
        if (endpoint.protocol !== "https:" || endpoint.href !== endpoint.origin + "/"
            || !(webQuery.protocol === "https:" || (webQuery.protocol === "http:" && loopback))
            || webQuery.username || webQuery.password || !apiKey
            || typeof serverAddress !== "string" || !/^[a-zA-Z0-9.:[\]-]{1,253}$/.test(serverAddress)
            || !Number.isSafeInteger(channel)
            || channel < 1 || port < 1 || port > 65535 || virtualServer < 1) {
            throw new Error("Set the public HTTPS origin, TS3 server address, dedicated channel and server-only WebQuery convars.");
        }
        settings = { apiKey, webQuery, virtualServer, channel, voiceActivation: voiceActivation === true };
        settings.serverUid = (await query("serverinfo"))?.virtualserver_unique_identifier;
        if (!settings.serverUid) throw new Error("WebQuery did not return the configured TeamSpeak server identity.");

        gateway = http.createServer({ requestTimeout: 5000, headersTimeout: 4000, keepAliveTimeout: 3000, maxHeaderSize: 8192 }, request);
        gateway.maxConnections = 1024;
        gateway.on("error", (error) => {
            console.error("[sky_voice] TeamSpeak gateway: " + error.message);
            signal("available", false);
        });
        gateway.listen(port, "127.0.0.1", () => {
            console.log("[sky_voice] TeamSpeak gateway listening on loopback port " + port + ".");
            signal("available", true);
        });
        sweep = setInterval(() => {
            const now = Date.now();
            for (const [code, ticket] of tickets) if (ticket.expires <= now) tickets.delete(code);
            for (const proof of proofs.values()) if (proof.expires <= now) expireProof(proof);
            for (const session of sessions.values()) {
                if (session.expires <= now) unlink(session, true);
                else if (session.online && now - session.seen > 2800) unlink(session, false);
            }
        }, 500);
    } catch (error) {
        console.error("[sky_voice] TeamSpeak gateway unavailable: " + error.message);
    }
});

on("onResourceStop", (name) => {
    if (name !== GetCurrentResourceName()) return;
    clearInterval(sweep);
    for (const session of sessions.values()) unlink(session, true);
    if (gateway) {
        gateway.close();
        gateway.closeAllConnections();
    }
});
