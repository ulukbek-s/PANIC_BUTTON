"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.devicesRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.devicesRouter = (0, express_1.Router)();
// POST /api/devices/register-token
exports.devicesRouter.post('/register-token', async (req, res) => {
    const { user_id, token } = req.body;
    if (!user_id || !token)
        return res.status(400).json({ error: 'user_id and token required' });
    try {
        const existing = await (0, db_1.query)('SELECT id FROM device_tokens WHERE user_id = $1 AND token = $2', [user_id, token]);
        if (existing.rows.length > 0)
            return res.json({ ok: true });
        await (0, db_1.query)('INSERT INTO device_tokens (id, user_id, token) VALUES ($1, $2, $3)', [(0, uuid_1.v4)(), user_id, token]);
        res.status(201).json({ ok: true });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to register device token', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
