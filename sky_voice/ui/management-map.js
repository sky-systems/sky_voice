"use strict";

function createVoiceManagementMap(selectPlayer) {
    // Keep the GTA world bounds in sync with the Jobs Tablet's default map geometry.
    const layers = [
        { file: "maps/san-andreas.webp", west: -4015.07959, north: 8286.018, width: 8837.37159, height: 12432.11 },
        { file: "maps/cayo-perico.webp", west: 3709.175, north: -4141.89, width: 1990.65, height: 1994.4 }
    ];
    const canvas = document.getElementById("admin-map");
    const context = canvas.getContext("2d");
    const controls = document.getElementById("admin-map-controls");
    const unavailable = document.getElementById("admin-map-unavailable");
    const towerToggle = document.getElementById("admin-show-towers");
    const clamp = (value, min, max) => Math.min(max, Math.max(min, value));
    const hasPosition = record => Number.isFinite(record?.x) && Number.isFinite(record.y);
    const resize = new ResizeObserver(scheduleDraw);
    let active = false;
    let camera, drag, frame, selected;
    let players = [], towers = [];

    function scheduleDraw() {
        if (active && frame === undefined) frame = requestAnimationFrame(draw);
    }

    function overview(width, height) {
        const first = players[0] || (towerToggle.checked && towers[0]);
        if (!first) return { x: 425, y: 2070, span: 12500 };

        let { x: west, y: south } = first;
        let east = west;
        let north = south;
        for (const point of towerToggle.checked ? [...players, ...towers] : players) {
            west = Math.min(west, point.x);
            east = Math.max(east, point.x);
            south = Math.min(south, point.y);
            north = Math.max(north, point.y);
        }
        const scale = Math.min(width / (east - west + 1800), height / (north - south + 1500));
        return { x: (west + east) / 2, y: (south + north) / 2, span: Math.min(width, height) / scale };
    }

    function projection() {
        const { clientWidth: width, clientHeight: height } = canvas;
        camera ??= overview(width, height);
        const scale = Math.min(width, height) / camera.span;
        return {
            width, height, scale,
            unit: document.documentElement.clientHeight / 100,
            x: worldX => width / 2 + (worldX - camera.x) * scale,
            y: worldY => height / 2 - (worldY - camera.y) * scale
        };
    }

    function drawPlayer(player, map, highlighted) {
        const radius = map.unit * (highlighted ? .64 : .43);
        const x = map.x(player.x);
        const y = map.y(player.y);
        context.beginPath();
        context.arc(x, y, radius, 0, Math.PI * 2);
        context.fillStyle = player.muted ? "#c4c4c4" : "#f5f5f5";
        context.strokeStyle = "#141414";
        context.lineWidth = map.unit * .22;
        context.fill();
        context.stroke();
        if (highlighted) {
            context.beginPath();
            context.arc(x, y, radius + map.unit * .45, 0, Math.PI * 2);
            context.strokeStyle = "#f5f5f5";
            context.lineWidth = map.unit * .16;
            context.stroke();
        }
    }

    function draw() {
        frame = undefined;
        if (!active || !context || !canvas.clientWidth || !canvas.clientHeight) return;
        const map = projection();
        const ratio = Math.min(window.devicePixelRatio || 1, 2);
        const width = Math.round(map.width * ratio);
        const height = Math.round(map.height * ratio);
        if (canvas.width !== width || canvas.height !== height) {
            canvas.width = width;
            canvas.height = height;
        }
        context.setTransform(ratio, 0, 0, ratio, 0, 0);
        context.clearRect(0, 0, map.width, map.height);

        for (const layer of layers) {
            if (!layer.image?.naturalWidth) continue;
            const x = map.x(layer.west);
            const y = map.y(layer.north);
            const width = layer.width * map.scale;
            const height = layer.height * map.scale;
            if (x + width <= 0 || y + height <= 0 || x >= map.width || y >= map.height) continue;
            context.drawImage(layer.image, x, y, width, height);
        }

        if (towerToggle.checked) {
            const size = map.unit * .63;
            context.lineWidth = map.unit * .15;
            for (const tower of towers) {
                const x = map.x(tower.x);
                const y = map.y(tower.y);
                context.beginPath();
                context.moveTo(x, y - size);
                context.lineTo(x + size, y);
                context.lineTo(x, y + size);
                context.lineTo(x - size, y);
                context.closePath();
                context.fillStyle = "#181818";
                context.strokeStyle = tower.enabled ? "#dbdbdb" : "#858585";
                context.fill();
                context.stroke();
            }
        }
        for (const player of players) {
            if (player.id !== selected?.id) drawPlayer(player, map, false);
        }
        if (hasPosition(selected)) drawPlayer(selected, map, true);
    }

    function zoom(factor, anchorX, anchorY) {
        if (!canvas.clientWidth || !canvas.clientHeight) return;
        const { width, height, scale } = projection();
        const span = clamp(camera.span * factor, 350, 19000);
        const change = (1 - span / camera.span) / scale;
        camera.x = clamp(camera.x + ((anchorX ?? width / 2) - width / 2) * change, -5200, 7000);
        camera.y = clamp(camera.y - ((anchorY ?? height / 2) - height / 2) * change, -7000, 9000);
        camera.span = span;
        scheduleDraw();
    }

    function pan(x, y) {
        const { scale } = projection();
        camera.x = clamp(camera.x - x / scale, -5200, 7000);
        camera.y = clamp(camera.y + y / scale, -7000, 9000);
        scheduleDraw();
    }

    function reset() {
        camera = undefined;
        scheduleDraw();
    }

    controls.addEventListener("click", event => {
        switch (event.target.closest("[data-map-action]")?.dataset.mapAction) {
            case "in": zoom(.72); break;
            case "out": zoom(1 / .72); break;
            case "overview": reset(); break;
        }
    });

    canvas.addEventListener("wheel", event => {
        if (!event.deltaY) return;
        event.preventDefault();
        zoom(event.deltaY < 0 ? .85 : 1 / .85, event.offsetX, event.offsetY);
    }, { passive: false });

    canvas.addEventListener("keydown", event => {
        const step = canvas.clientHeight * .15;
        if (event.key === "ArrowLeft") pan(step, 0);
        else if (event.key === "ArrowRight") pan(-step, 0);
        else if (event.key === "ArrowUp") pan(0, step);
        else if (event.key === "ArrowDown") pan(0, -step);
        else if (event.key === "+" || event.key === "=") zoom(.72);
        else if (event.key === "-") zoom(1 / .72);
        else if (event.key === "Home") reset();
        else return;
        event.preventDefault();
    });

    canvas.addEventListener("pointerdown", event => {
        if (drag || event.button !== 0) return;
        drag = { id: event.pointerId, x: event.clientX, y: event.clientY, moved: false };
        canvas.setPointerCapture(event.pointerId);
    });

    canvas.addEventListener("pointermove", event => {
        if (drag?.id !== event.pointerId) return;
        const x = event.clientX - drag.x;
        const y = event.clientY - drag.y;
        if (!drag.moved && Math.hypot(x, y) < projection().unit * .5) return;
        drag.moved = true;
        drag.x = event.clientX;
        drag.y = event.clientY;
        canvas.dataset.dragging = "true";
        pan(x, y);
    });

    canvas.addEventListener("pointerup", event => {
        if (drag?.id !== event.pointerId || drag.moved) return;
        const map = projection();
        let hitsWithin = map.unit * 1.2;
        let closest;
        for (const player of players) {
            const distance = Math.hypot(event.offsetX - map.x(player.x), event.offsetY - map.y(player.y));
            if (distance < hitsWithin) {
                hitsWithin = distance;
                closest = player;
            }
        }
        if (closest) selectPlayer(closest.id);
    });

    canvas.addEventListener("lostpointercapture", () => {
        drag = undefined;
        delete canvas.dataset.dragging;
    });


    return {
        open() {
            if (active) return;
            active = true;
            resize.observe(canvas);
            for (const layer of layers) {
                if (layer.image) continue;
                layer.image = new Image();
                layer.image.addEventListener("load", scheduleDraw, { once: true });
                layer.image.addEventListener("error", () => { unavailable.hidden = false; }, { once: true });
                layer.image.src = layer.file;
            }
        },
        close() {
            if (!active) return;
            active = false;
            resize.disconnect();
            if (frame !== undefined) cancelAnimationFrame(frame);
            frame = camera = drag = selected = undefined;
            players = [];
            towers = [];
        },
        update(nextPlayers, nextTowers, player, fit) {
            if (!active) return;
            players = nextPlayers.filter(hasPosition);
            towers = nextTowers.filter(hasPosition);
            selected = player;
            if (fit) reset();
            else scheduleDraw();
        },
        focus(player) {
            if (!active || !hasPosition(player) || !canvas.clientWidth || !canvas.clientHeight) return;
            projection();
            camera.x = player.x;
            camera.y = player.y;
            camera.span = Math.min(camera.span, 2100);
            scheduleDraw();
        }
    };
}
