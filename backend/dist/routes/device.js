"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.deviceRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.deviceRouter = (0, express_1.Router)();
// POST /api/device/battery
exports.deviceRouter.post('/battery', async (req, res) => {
    const { session_id, battery_level } = req.body;
    if (!session_id || typeof battery_level !== 'number') {
        return res.status(400).json({ error: 'Missing or invalid fields' });
    }
    try {
        await (0, db_1.query)(`INSERT INTO device_battery (id, session_id, battery_level, created_at)
       VALUES ($1, $2, $3, NOW())`, [(0, uuid_1.v4)(), session_id, battery_level]);
        if (battery_level <= 10) {
            // In real life you would notify contacts that device battery is critical.
            // eslint-disable-next-line no-console
            console.log(`[battery] Critical battery (${battery_level}%) for session ${session_id}`);
        }
        res.status(201).json({ ok: true });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to store battery status', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
