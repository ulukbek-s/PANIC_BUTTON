import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const locationRouter = Router();

interface LocationUpdateBody {
  session_id: string;
  latitude: number;
  longitude: number;
  timestamp: string;
}

// POST /api/location/update
locationRouter.post('/update', async (req, res) => {
  const { session_id, latitude, longitude, timestamp } = req.body as LocationUpdateBody;
  if (!session_id || typeof latitude !== 'number' || typeof longitude !== 'number' || !timestamp) {
    return res.status(400).json({ error: 'Missing or invalid fields' });
  }

  try {
    await query(
      `INSERT INTO locations (id, session_id, latitude, longitude, timestamp)
       VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), session_id, latitude, longitude, new Date(timestamp).toISOString()],
    );
    res.status(201).json({ ok: true });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to store location update', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

