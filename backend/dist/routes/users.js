"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.usersRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const db_1 = require("../db");
exports.usersRouter = (0, express_1.Router)();
// Simple email + password-hash based auth placeholder.
// In a real system you would use proper password hashing (bcrypt/argon2) and JWTs.
exports.usersRouter.post('/register', async (req, res) => {
    const { email, password_hash } = req.body;
    if (!email || !password_hash)
        return res.status(400).json({ error: 'email and password_hash required' });
    try {
        const existing = await (0, db_1.query)('SELECT id FROM users WHERE email = $1', [email]);
        if (existing.rows.length > 0)
            return res.status(409).json({ error: 'User already exists' });
        const id = (0, uuid_1.v4)();
        await (0, db_1.query)('INSERT INTO users (id, email, password_hash, created_at) VALUES ($1, $2, $3, NOW())', [id, email, password_hash]);
        res.status(201).json({ user_id: id });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to register user', e);
        res.status(500).json({ error: 'Internal server error' });
    }
});
