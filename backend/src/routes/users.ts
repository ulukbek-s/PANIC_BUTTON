import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const usersRouter = Router();

// Simple email + password-hash based auth placeholder.
// In a real system you would use proper password hashing (bcrypt/argon2) and JWTs.

usersRouter.post('/register', async (req, res) => {
  const { email, password_hash } = req.body as { email: string; password_hash: string };
  if (!email || !password_hash) return res.status(400).json({ error: 'email and password_hash required' });
  try {
    const existing = await query('SELECT id FROM users WHERE email = $1', [email]);
    if (existing.rows.length > 0) return res.status(409).json({ error: 'User already exists' });
    const id = uuidv4();
    await query(
      'INSERT INTO users (id, email, password_hash, created_at) VALUES ($1, $2, $3, NOW())',
      [id, email, password_hash],
    );
    res.status(201).json({ user_id: id });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to register user', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

