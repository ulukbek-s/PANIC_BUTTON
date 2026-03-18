import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const contactsRouter = Router();

// GET /api/contacts?user_id=...
contactsRouter.get('/', async (req, res) => {
  const userId = req.query.user_id as string | undefined;
  if (!userId) return res.status(400).json({ error: 'user_id is required' });
  try {
    const result = await query(
      'SELECT id, name, phone_number, email, relationship FROM emergency_contacts WHERE user_id = $1',
      [userId],
    );
    res.json(result.rows);
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to list contacts', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/contacts
contactsRouter.post('/', async (req, res) => {
  const { user_id, name, phone_number, email, relationship } = req.body as {
    user_id: string;
    name: string;
    phone_number?: string;
    email?: string;
    relationship?: string;
  };
  if (!user_id || !name) return res.status(400).json({ error: 'user_id and name required' });
  const id = uuidv4();
  try {
    await query(
      `INSERT INTO emergency_contacts (id, user_id, name, phone_number, email, relationship)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [id, user_id, name, phone_number ?? null, email ?? null, relationship ?? null],
    );
    res.status(201).json({ id });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to create contact', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

