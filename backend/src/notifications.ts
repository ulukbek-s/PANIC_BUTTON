import sgMail from '@sendgrid/mail';
import fetch from 'node-fetch';

import { query } from './db';
import admin, { initialized as firebaseInitialized } from './firebase';

const {
  SENDGRID_API_KEY,
  SENDGRID_FROM_EMAIL,
  TELEGRAM_BOT_TOKEN,
} = process.env;

if (SENDGRID_API_KEY) {
  sgMail.setApiKey(SENDGRID_API_KEY);
}

export async function sendEmailAlert(to: string, subject: string, text: string): Promise<void> {
  if (!SENDGRID_API_KEY || !SENDGRID_FROM_EMAIL) {
    // eslint-disable-next-line no-console
    console.warn('[notifications] SendGrid is not configured, skipping email');
    return;
  }
  await sgMail.send({
    to,
    from: SENDGRID_FROM_EMAIL,
    subject,
    text,
  });
}

export async function sendPushAlert(userId: string, title: string, body: string): Promise<void> {
  if (!firebaseInitialized) {
    // eslint-disable-next-line no-console
    console.warn('[notifications] Firebase Admin not initialized, skipping push');
    return;
  }
  const tokensResult = await query<{ token: string }>(
    'SELECT token FROM device_tokens WHERE user_id = $1',
    [userId],
  );
  const tokens = tokensResult.rows.map((r) => r.token);
  if (tokens.length === 0) return;

  try {
    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title,
        body,
      },
    });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.error('[notifications] Failed to send push notifications', e);
  }
}

export async function sendTelegramAlert(chatId: string, text: string): Promise<void> {
  if (!TELEGRAM_BOT_TOKEN) {
    // eslint-disable-next-line no-console
    console.warn('[notifications] TELEGRAM_BOT_TOKEN not set, skipping Telegram');
    return;
  }
  const url = `https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage`;
  await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      chat_id: chatId,
      text,
      disable_web_page_preview: false,
    }),
  });
}

