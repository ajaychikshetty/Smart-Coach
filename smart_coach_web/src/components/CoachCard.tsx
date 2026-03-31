import { Users } from 'lucide-react';
import type { Coach } from '../types';

interface CoachCardProps {
  coach: Coach;
}

export function CoachCard({ coach }: CoachCardProps) {
  const percentage = Math.min(coach.crowd_estimate * 10, 100);

  const statusColors = {
    NORMAL: 'bg-green-500/10 text-green-500 border-green-500/20',
    CROWDED: 'bg-orange-500/10 text-orange-500 border-orange-500/20',
    OVERCROWDED: 'bg-red-500/10 text-red-500 border-red-500/20'
  };

  const progressColors = {
    NORMAL: 'bg-green-500',
    CROWDED: 'bg-orange-500',
    OVERCROWDED: 'bg-red-500'
  };

  return (
    <div className="bg-gray-900 border border-gray-800 rounded-lg p-5 hover:border-gray-700 transition-all">
      <div className="flex items-start justify-between mb-4">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 bg-gray-800 rounded-lg flex items-center justify-center">
            <Users className="w-5 h-5 text-gray-400" />
          </div>
          <div>
            <h3 className="text-lg font-semibold text-white">{coach.coach_id}</h3>
            <p className="text-xs text-gray-500">Coach</p>
          </div>
        </div>
        <span className={`px-3 py-1 rounded-md text-xs font-medium border ${statusColors[coach.status]}`}>
          {coach.status}
        </span>
      </div>

      <div className="space-y-3">
        <div className="flex justify-between items-baseline">
          <span className="text-sm text-gray-400">Crowd Estimate</span>
          <span className="text-2xl font-bold text-white">{coach.crowd_estimate.toFixed(1)}</span>
        </div>

        <div className="space-y-2">
          <div className="flex justify-between items-baseline">
            <span className="text-sm text-gray-400">Capacity</span>
            <span className="text-sm font-medium text-white">{percentage.toFixed(0)}%</span>
          </div>
          <div className="w-full bg-gray-800 rounded-full h-2 overflow-hidden">
            <div
              className={`h-full ${progressColors[coach.status]} transition-all duration-500 rounded-full`}
              style={{ width: `${percentage}%` }}
            />
          </div>
        </div>
      </div>
    </div>
  );
}
