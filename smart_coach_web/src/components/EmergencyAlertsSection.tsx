import { AlertCircle } from 'lucide-react';
import type { Alert } from '../types';

interface EmergencyAlertsSectionProps {
  alerts: Alert[];
}

export function EmergencyAlertsSection({ alerts }: EmergencyAlertsSectionProps) {
  const emergencyAlerts = alerts.filter(a => a.priority === 'HIGH');

  return (
    <div className="bg-gray-900 border border-gray-800 rounded-lg p-6">
      <div className="flex items-center gap-2 mb-4">
        <AlertCircle className="w-5 h-5 text-red-500" />
        <h2 className="text-lg font-semibold text-white">Emergency Alerts</h2>
        {emergencyAlerts.length > 0 && (
          <span className="ml-auto bg-red-500 text-white text-xs font-medium px-2 py-1 rounded animate-pulse">
            {emergencyAlerts.length} ACTIVE
          </span>
        )}
      </div>

      {emergencyAlerts.length === 0 ? (
        <p className="text-sm text-gray-500">No emergency alerts</p>
      ) : (
        <div className="space-y-3">
          {emergencyAlerts.map((alert, index) => (
            <div
              key={index}
              className="bg-red-500/10 border border-red-500/30 rounded-lg p-4"
            >
              <div className="flex items-start gap-3">
                <AlertCircle className="w-5 h-5 text-red-500 mt-0.5 flex-shrink-0" />
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-1">
                    <span className="text-sm font-semibold text-white">Coach {alert.coach_id}</span>
                    <span className="text-xs font-medium px-2 py-0.5 bg-red-500 text-white rounded">
                      {alert.priority}
                    </span>
                  </div>
                  <p className="text-sm text-gray-300">{alert.message}</p>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
