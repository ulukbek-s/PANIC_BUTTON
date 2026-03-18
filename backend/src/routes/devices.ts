import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const devicesRouter = Router();

// POST /api/devices/register-token
devicesRouter.post('/register-token', async (req, res) => {
  const { user_id, token } = req.body as { user_id: string; token: string };
  if (!user_id || !token) return res.status(400).json({ error: 'user_id and token required' });

  try {
    const existing = await query(
      'SELECT id FROM device_tokens WHERE user_id = $1 AND token = $2',
      [user_id, token],
    );
    if (existing.rows.length > 0) return res.json({ ok: true });

    await query(
      'INSERT INTO device_tokens (id, user_id, token) VALUES ($1, $2, $3)',
      [uuidv4(), user_id, token],
    );
    res.status(201).json({ ok: true });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to register device token', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

