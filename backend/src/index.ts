import cors from 'cors';
import express from 'express';
import { config } from './config';
import { emergencyRouter } from './routes/emergency';
import { locationRouter } from './routes/location';
import { deviceRouter } from './routes/device';
import { journeyRouter } from './routes/journey';
import { usersRouter } from './routes/users';
import { contactsRouter } from './routes/contacts';
import { devicesRouter } from './routes/devices';

const app = express();

app.use(cors());
app.use(express.json());

app.get('/health', (_req, res) => {
  res.json({ ok: true });
});

app.use('/api/emergency', emergencyRouter);
app.use('/api/location', locationRouter);
app.use('/api/device', deviceRouter);
app.use('/api/journey', journeyRouter);
app.use('/api/users', usersRouter);
app.use('/api/contacts', contactsRouter);
app.use('/api/devices', devicesRouter);

app.use((err: any, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  // eslint-disable-next-line no-console
  console.error('Unhandled error', err);
  res.status(500).json({ error: 'Internal server error' });
});

app.listen(config.port, () => {
  // eslint-disable-next-line no-console
  console.log(`Panic Button backend listening on port ${config.port}`);
});

