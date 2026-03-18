"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.locationRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.locationRouter = (0, express_1.Router)();
// POST /api/location/update
exports.locationRouter.post('/update', async (req, res) => {
    const { session_id, latitude, longitude, timestamp } = req.body;
    if (!session_id || typeof latitude !== 'number' || typeof longitude !== 'number' || !timestamp) {
        return res.status(400).json({ error: 'Missing or invalid fields' });
    }
    try {
        await (0, db_1.query)(`INSERT INTO locations (id, session_id, latitude, longitude, timestamp)
       VALUES ($1, $2, $3, $4, $5)`, [(0, uuid_1.v4)(), session_id, latitude, longitude, new Date(timestamp).toISOString()]);
        res.status(201).json({ ok: true });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to store location update', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
