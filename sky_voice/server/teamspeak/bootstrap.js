"use strict";

on("sky_voice:ts3:boot", (serverUid, channel) => {
    const root = GetResourcePath(GetCurrentResourceName());
    require(root + "/server/teamspeak/session.js")(serverUid, channel);
});
