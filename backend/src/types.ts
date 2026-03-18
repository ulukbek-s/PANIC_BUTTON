export type SessionStatus = 'active' | 'resolved' | 'cancelled';

export interface EmergencySession {
  id: string;
  user_id: string;
  start_time: string;
  end_time: string | null;
  status: SessionStatus;
  initial_latitude: number;
  initial_longitude: number;
}

