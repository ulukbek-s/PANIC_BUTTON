import admin from 'firebase-admin';
import { readFileSync } from 'fs';
import path from 'path';

// Path to service account JSON. You can override via FIREBASE_SERVICE_ACCOUNT env.
const serviceAccountPath =
  process.env.FIREBASE_SERVICE_ACCOUNT ||
  path.join(__dirname, '..', 'firebase-service-account.json');

let initialized = false;

try {
  const json = readFileSync(serviceAccountPath, 'utf8');
  const serviceAccount = JSON.parse(json);

  if (!admin.apps.length) {
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount as admin.ServiceAccount),
    });
  }
  initialized = true;
  // eslint-disable-next-line no-console
  console.log('[firebase] Initialized Firebase Admin SDK');
} catch (e) {
  // eslint-disable-next-line no-console
  console.warn('[firebase] Failed to initialize Firebase Admin SDK. Push notifications will be disabled.', e);
}

export { initialized };
export default admin;

