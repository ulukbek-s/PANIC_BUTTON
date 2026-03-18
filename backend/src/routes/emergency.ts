import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { query } from '../db';
import type { EmergencySession } from '../types';
import { sendEmailAlert, sendPushAlert, sendTelegramAlert } from '../notifications';

export const emergencyRouter = Router();

interface AlertBody {
  user_id: string;
  latitude: number;
  longitude: number;
  timestamp: string;
}

// POST /api/emergency/alert
// Creates new emergency session, stores initial location, triggers notifications and escalation.
emergencyRouter.post('/alert', async (req, res) => {
  const { user_id, latitude, longitude, timestamp } = req.body as AlertBody;
  if (!user_id || typeof latitude !== 'number' || typeof longitude !== 'number' || !timestamp) {
    return res.status(400).json({ error: 'Missing or invalid fields' });
  }

  const sessionId = uuidv4();
  const startedAt = new Date(timestamp);

  try {
    await query(
      `INSERT INTO emergency_sessions
       (id, user_id, start_time, status, initial_latitude, initial_longitude)
       VALUES ($1, $2, $3, 'active', $4, $5)`,
      [sessionId, user_id, startedAt.toISOString(), latitude, longitude],
    );

    await query(
      `INSERT INTO locations (id, session_id, latitude, longitude, timestamp)
       VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), sessionId, latitude, longitude, startedAt.toISOString()],
    );

    await query(
      `INSERT INTO incident_history (id, user_id, session_id, start_time, location, resolved)
       VALUES ($1, $2, $3, $4, POINT($5, $6), false)`,
      [uuidv4(), user_id, sessionId, startedAt.toISOString(), latitude, longitude],
    );

    // Load emergency contacts for this user.
    const contacts = await query<{
      name: string;
      phone_number: string | null;
      email: string | null;
      telegram_chat_id: string | null;
    }>('SELECT name, phone_number, email, telegram_chat_id FROM emergency_contacts WHERE user_id = $1', [user_id]);

    const alertText = `Emergency alert from user ${user_id}.
Location: https://maps.google.com/?q=${latitude},${longitude}
Time: ${startedAt.toISOString()}`;

    // Fire-and-forget notifications; we don't want to block the response on third-party providers.
    void (async () => {
      for (const c of contacts.rows) {
        if (c.email) {
          try {
            await sendEmailAlert(
              c.email,
              'Panic Button – Emergency alert',
              alertText,
            );
          } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to send email', e);
          }
        }
        if (c.telegram_chat_id) {
          try {
            await sendTelegramAlert(c.telegram_chat_id, alertText);
          } catch (e) {
            // eslint-disable-next-line no-console
            console.error('Failed to send Telegram', e);
          }
        }
      }

      try {
        await sendPushAlert(
          user_id,
          'Emergency alert',
          'Emergency is active – open the app for details.',
        );
      } catch (e) {
        // eslint-disable-next-line no-console
        console.error('Failed to send push notifications', e);
      }
    })();

    res.status(201).json({ session_id: sessionId });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to create emergency alert', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/emergency/session/:id - returns session details and latest locations (for dashboard).
emergencyRouter.get('/session/:id', async (req, res) => {
  const { id } = req.params;
  try {
    const sessionResult = await query<EmergencySession>(
      'SELECT * FROM emergency_sessions WHERE id = $1',
      [id],
    );
    if (sessionResult.rows.length === 0) {
      return res.status(404).json({ error: 'Session not found' });
    }
    const session = sessionResult.rows[0];
    const locations = await query(
      'SELECT latitude, longitude, timestamp FROM locations WHERE session_id = $1 ORDER BY timestamp ASC',
      [id],
    );
    res.json({
      session,
      locations: locations.rows,
    });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('Failed to fetch session', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

