import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';

export const deviceRouter = Router();

interface BatteryBody {
  session_id: string;
  battery_level: number;
}

// POST /api/device/battery
deviceRouter.post('/battery', async (req, res) => {
  const { session_id, battery_level } = req.body as BatteryBody;
  if (!session_id || typeof battery_level !== 'number') {
    return res.status(400).json({ error: 'Missing or invalid fields' });
  }

  try {
    await query(
      `INSERT INTO device_battery (id, session_id, battery_level, created_at)
       VALUES ($1, $2, $3, NOW())`,
      [uuidv4(), session_id, battery_level],
    );

    if (battery_level <= 10) {
      // In real life you would notify contacts that device battery is critical.
      // eslint-disable-next-line no-console
      console.log(`[battery] Critical battery (${battery_level}%) for session ${session_id}`);
    }

    res.status(201).json({ ok: true });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to store battery status', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

