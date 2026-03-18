import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const journeyRouter = Router();

interface StartJourneyBody {
  user_id: string;
  destination: string;
  eta_iso: string; // ISO string for expected arrival time
  start_latitude?: number;
  start_longitude?: number;
}

// POST /api/journey/start
journeyRouter.post('/start', async (req, res) => {
  const { user_id, destination, eta_iso, start_latitude, start_longitude } = req.body as StartJourneyBody;
  if (!user_id || !destination || !eta_iso) {
    return res.status(400).json({ error: 'Missing fields' });
  }
  const id = uuidv4();
  try {
    await query(
      `INSERT INTO journeys
       (id, user_id, destination, expected_arrival, start_time, start_latitude, start_longitude, status)
       VALUES ($1, $2, $3, $4, NOW(), $5, $6, 'active')`,
      [id, user_id, destination, new Date(eta_iso).toISOString(), start_latitude ?? null, start_longitude ?? null],
    );
    res.status(201).json({ journey_id: id });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to start journey', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/journey/confirm-safe
journeyRouter.post('/confirm-safe', async (req, res) => {
  const { journey_id } = req.body as { journey_id: string };
  if (!journey_id) return res.status(400).json({ error: 'journey_id required' });
  try {
    await query(
      `UPDATE journeys SET status = 'arrived', arrived_at = NOW() WHERE id = $1`,
      [journey_id],
    );
    res.json({ ok: true });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to confirm journey', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

