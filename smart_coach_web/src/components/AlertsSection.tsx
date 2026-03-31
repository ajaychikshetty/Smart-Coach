import { AlertTriangle } from 'lucide-react';
import type { Alert } from '../types';

interface AlertsSectionProps {
  alerts: Alert[];
}

export function AlertsSection({ alerts }: AlertsSectionProps) {
  if (alerts.length === 0) {
    return (
      <div className="bg-gray-900 border border-gray-800 rounded-lg p-6">
        <h2 className="text-lg font-semibold text-white mb-4">Active Alerts</h2>
        <p className="text-sm text-gray-500">No active alerts</p>
      </div>
    );
  }

  const priorityColors = {
    HIGH: 'border-red-500 bg-red-500/5 text-red-500',
    MEDIUM: 'border-yellow-500 bg-yellow-500/5 text-yellow-500',
    LOW: 'border-gray-600 bg-gray-800/50 text-gray-400'
  };

  return (
    <div className="bg-gray-900 border border-red-500/30 rounded-lg p-6">
      <div className="flex items-center gap-2 mb-4">
        <AlertTriangle className="w-5 h-5 text-red-500" />
        <h2 className="text-lg font-semibold text-white">Active Alerts</h2>
        <span className="ml-auto bg-red-500/10 text-red-500 text-xs font-medium px-2 py-1 rounded">
          {alerts.length}
        </span>
      </div>

      <div className="space-y-3">
        {alerts.map((alert, index) => (
          <div
            key={index}
            className={`border-l-4 ${priorityColors[alert.priority]} rounded p-4`}
          >
            <div className="flex items-start justify-between gap-4">
              <div className="flex-1">
                <div className="flex items-center gap-2 mb-1">
                  <span className="text-xs font-medium px-2 py-0.5 bg-gray-800 text-gray-300 rounded">
                    {alert.coach_id}
                  </span>
                  <span className={`text-xs font-medium ${priorityColors[alert.priority].split(' ')[2]}`}>
                    {alert.priority}
                  </span>
                </div>
                <p className="text-sm text-gray-300">{alert.message}</p>
                <p className="text-xs text-gray-500 mt-1">{alert.type}</p>
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
