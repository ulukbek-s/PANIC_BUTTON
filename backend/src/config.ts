import dotenv from 'dotenv';

dotenv.config();

export const config = {
  port: Number(process.env.PORT || 4000),
  databaseUrl: process.env.DATABASE_URL || '',
  // In real deployment you would configure SMS/email/push providers here.
};

if (!config.databaseUrl) {
  // eslint-disable-next-line no-console
  console.warn('[config] DATABASE_URL is not set. Backend will not be able to talk to Postgres.');
}

