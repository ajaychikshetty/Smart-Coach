export interface GPS {
  latitude: number;
  longitude: number;
  speed_kmph: number;
}

export interface Coach {
  occupancy_percent: number;
  coach_id: string;
  crowd_estimate: number;
  status: 'NORMAL' | 'CROWDED' | 'OVERCROWDED';
  last_updated: string;
}

export interface Alert {
  type: string;
  coach_id: string;
  message: string;
  priority: 'HIGH' | 'MEDIUM' | 'LOW';
}

export interface TrainData {
  train_id: string;
  timestamp: string;
  gps: GPS;
  coaches: Coach[];
  alerts: Alert[];
}
export interface EmergencyAlert {
  device_id: string;
  train_id: string;
  coach_id: string;
  location: {
    latitude: number | string | null;
    longitude: number | string | null;
  };
  type: string;
  priority: string;
  timestamp: string;
}