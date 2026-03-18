"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.journeyRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.journeyRouter = (0, express_1.Router)();
// POST /api/journey/start
exports.journeyRouter.post('/start', async (req, res) => {
    const { user_id, destination, eta_iso, start_latitude, start_longitude } = req.body;
    if (!user_id || !destination || !eta_iso) {
        return res.status(400).json({ error: 'Missing fields' });
    }
    const id = (0, uuid_1.v4)();
    try {
        await (0, db_1.query)(`INSERT INTO journeys
       (id, user_id, destination, expected_arrival, start_time, start_latitude, start_longitude, status)
       VALUES ($1, $2, $3, $4, NOW(), $5, $6, 'active')`, [id, user_id, destination, new Date(eta_iso).toISOString(), start_latitude ?? null, start_longitude ?? null]);
        res.status(201).json({ journey_id: id });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to start journey', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
// POST /api/journey/confirm-safe
exports.journeyRouter.post('/confirm-safe', async (req, res) => {
    const { journey_id } = req.body;
    if (!journey_id)
        return res.status(400).json({ error: 'journey_id required' });
    try {
        await (0, db_1.query)(`UPDATE journeys SET status = 'arrived', arrived_at = NOW() WHERE id = $1`, [journey_id]);
        res.json({ ok: true });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to confirm journey', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
