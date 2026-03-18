-- Users
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Emergency contacts
CREATE TABLE IF NOT EXISTS emergency_contacts (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  phone_number TEXT,
  email TEXT,
  telegram_chat_id TEXT,
  relationship TEXT
);

-- Emergency sessions
CREATE TABLE IF NOT EXISTS emergency_sessions (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  status TEXT NOT NULL CHECK (status IN ('active', 'resolved', 'cancelled')),
  initial_latitude DOUBLE PRECISION NOT NULL,
  initial_longitude DOUBLE PRECISION NOT NULL
);

-- Location updates
CREATE TABLE IF NOT EXISTS locations (
  id UUID PRIMARY KEY,
  session_id UUID NOT NULL REFERENCES emergency_sessions(id) ON DELETE CASCADE,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  timestamp TIMESTAMPTZ NOT NULL
);

-- Incident history (summary records per session)
CREATE TABLE IF NOT EXISTS incident_history (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id UUID NOT NULL REFERENCES emergency_sessions(id) ON DELETE CASCADE,
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  location POINT,
  resolved BOOLEAN NOT NULL DEFAULT false
);

-- Device battery samples per session
CREATE TABLE IF NOT EXISTS device_battery (
  id UUID PRIMARY KEY,
  session_id UUID NOT NULL REFERENCES emergency_sessions(id) ON DELETE CASCADE,
  battery_level INTEGER NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Device tokens for push notifications (FCM/APNs)
CREATE TABLE IF NOT EXISTS device_tokens (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Monitored journeys
CREATE TABLE IF NOT EXISTS journeys (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  destination TEXT NOT NULL,
  expected_arrival TIMESTAMPTZ NOT NULL,
  start_time TIMESTAMPTZ NOT NULL,
  start_latitude DOUBLE PRECISION,
  start_longitude DOUBLE PRECISION,
  status TEXT NOT NULL CHECK (status IN ('active', 'arrived', 'escalated')),
  arrived_at TIMESTAMPTZ
);

