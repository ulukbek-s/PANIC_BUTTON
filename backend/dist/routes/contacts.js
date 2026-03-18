"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.contactsRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.contactsRouter = (0, express_1.Router)();
// GET /api/contacts?user_id=...
exports.contactsRouter.get('/', async (req, res) => {
    const userId = req.query.user_id;
    if (!userId)
        return res.status(400).json({ error: 'user_id is required' });
    try {
        const result = await (0, db_1.query)('SELECT id, name, phone_number, email, relationship FROM emergency_contacts WHERE user_id = $1', [userId]);
        res.json(result.rows);
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to list contacts', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
// POST /api/contacts
exports.contactsRouter.post('/', async (req, res) => {
    const { user_id, name, phone_number, email, relationship } = req.body;
    if (!user_id || !name)
        return res.status(400).json({ error: 'user_id and name required' });
    const id = (0, uuid_1.v4)();
    try {
        await (0, db_1.query)(`INSERT INTO emergency_contacts (id, user_id, name, phone_number, email, relationship)
       VALUES ($1, $2, $3, $4, $5, $6)`, [id, user_id, name, phone_number ?? null, email ?? null, relationship ?? null]);
        res.status(201).json({ id });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to create contact', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
