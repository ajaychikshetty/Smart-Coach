import { MapPin, Navigation } from 'lucide-react';
import type { GPS } from '../types';

interface GPSInfoCardProps {
  gps: GPS;
}

export function GPSInfoCard({ gps }: GPSInfoCardProps) {
  return (
    <div className="bg-gray-900 border border-gray-800 rounded-lg p-6">
      <div className="flex items-center gap-2 mb-4">
        <MapPin className="w-5 h-5 text-gray-400" />
        <h2 className="text-lg font-semibold text-white">GPS Information</h2>
      </div>

      <div className="space-y-4">
        <div className="flex items-center justify-between py-2 border-b border-gray-800">
          <span className="text-sm text-gray-400">Latitude</span>
          <span className="text-sm font-medium text-white font-mono">{gps.latitude.toFixed(4)}°</span>
        </div>

        <div className="flex items-center justify-between py-2 border-b border-gray-800">
          <span className="text-sm text-gray-400">Longitude</span>
          <span className="text-sm font-medium text-white font-mono">{gps.longitude.toFixed(4)}°</span>
        </div>

        <div className="flex items-center justify-between py-2">
          <div className="flex items-center gap-2">
            <Navigation className="w-4 h-4 text-gray-400" />
            <span className="text-sm text-gray-400">Speed</span>
          </div>
          <span className="text-lg font-semibold text-white">{gps.speed_kmph.toFixed(1)} <span className="text-sm text-gray-400">km/h</span></span>
        </div>
      </div>
    </div>
  );
}
