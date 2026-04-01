import { useEffect, useState } from 'react';
import { AlertTriangle, Loader2, MapPin, Smartphone, Train } from 'lucide-react';
import type { EmergencyAlert } from '../types';

const EMERGENCY_API = 'https://uzfvcan017.execute-api.ap-south-1.amazonaws.com/alert/12951'; // 👈 confirm path
const POLL_INTERVAL = 5000;

export function EmergencyAlertsSections() {
    const [alerts, setAlerts] = useState<EmergencyAlert[]>([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState<string | null>(null);

    const fetchAlerts = async () => {
        try {
            const res = await fetch(EMERGENCY_API);
            if (!res.ok) throw new Error(`${res.status}`);
            const data = await res.json();
            // handle both {alerts: [...]} and plain array
            setAlerts(Array.isArray(data) ? data : data.alerts ?? []);
            setError(null);
        } catch (e) {
            setError(e instanceof Error ? e.message : 'Failed to fetch');
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchAlerts();
        const interval = setInterval(fetchAlerts, POLL_INTERVAL);
        return () => clearInterval(interval);
    }, []);

    return (
        <div className="bg-gray-950 border border-gray-800 rounded-xl p-5">
            {/* Header */}
            <div className="flex items-center justify-between mb-4">
                <div className="flex items-center gap-2">
                    <div className="w-2 h-2 rounded-full bg-red-500 animate-pulse" />
                    <h2 className="text-sm font-semibold text-gray-400 uppercase tracking-wide">
                        Emergency Alerts
                    </h2>
                </div>
                {!loading && (
                    <span className="text-xs text-gray-600">
                        {alerts.length} total
                    </span>
                )}
            </div>

            {/* Loading */}
            {loading && (
                <div className="flex items-center justify-center py-8">
                    <Loader2 className="w-5 h-5 text-gray-500 animate-spin" />
                </div>
            )}

            {/* Error */}
            {error && (
                <div className="flex items-center gap-2 text-red-400 text-sm py-4">
                    <AlertTriangle className="w-4 h-4 flex-shrink-0" />
                    <span>Could not load alerts: {error}</span>
                </div>
            )}

            {/* Empty */}
            {!loading && !error && alerts.length === 0 && (
                <p className="text-gray-600 text-sm text-center py-8">
                    No emergency alerts
                </p>
            )}

            {/* Alert list — newest first */}
            {!loading && !error && alerts.length > 0 && (
                <div className="space-y-3 max-h-96 overflow-y-auto pr-1">
                    {[...alerts]
                        .sort((a, b) =>
                            new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime()
                        )
                        .map((alert, i) => (
                            <AlertCard key={`${alert.device_id}-${alert.timestamp}-${i}`} alert={alert} />
                        ))}
                </div>
            )}
        </div>
    );
} function AlertCard({ alert }: { alert: EmergencyAlert }) {
    const time = new Date(alert.timestamp);
    const timeStr = time.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' });
    const dateStr = time.toLocaleDateString([], { day: '2-digit', month: 'short' });

    const lat = alert.location?.latitude != null ? Number(alert.location.latitude) : null;
    const lng = alert.location?.longitude != null ? Number(alert.location.longitude) : null;
    const hasLocation = lat != null && lng != null && !isNaN(lat) && !isNaN(lng);

    // 👇 Add this
    const [address, setAddress] = useState<string | null>(null);

    useEffect(() => {
        if (!hasLocation) return;
        fetch(`https://nominatim.openstreetmap.org/reverse?lat=${lat}&lon=${lng}&format=json`)
            .then(res => res.json())
            .then(data => setAddress(data.display_name ?? null))
            .catch(() => setAddress(null));
    }, [lat, lng, hasLocation]);

    return (
        <div className="bg-red-950/30 border border-red-900/50 rounded-lg p-4">
            {/* Top row */}
            <div className="flex items-start justify-between gap-2 mb-3">
                <div className="flex items-center gap-2">
                    <AlertTriangle className="w-4 h-4 text-red-400 flex-shrink-0 mt-0.5" />
                    <span className="text-red-400 font-semibold text-sm">{alert.type}</span>
                    <span className="text-xs bg-red-900/60 text-red-300 px-2 py-0.5 rounded-full">
                        {alert.priority}
                    </span>
                </div>
                <div className="text-right flex-shrink-0">
                    <p className="text-gray-300 text-xs font-medium">{timeStr}</p>
                    <p className="text-gray-600 text-xs">{dateStr}</p>
                </div>
            </div>

            {/* Info rows */}
            <div className="space-y-1.5">
                <div className="flex items-center gap-2 text-xs text-gray-400">
                    <Smartphone className="w-3 h-3 flex-shrink-0" />
                    <span className="font-mono text-gray-300">{alert.device_id}</span>
                </div>
                <div className="flex items-center gap-2 text-xs text-gray-400">
                    <Train className="w-3 h-3 flex-shrink-0" />
                    <span>Train <span className="text-gray-300">{alert.train_id}</span></span>
                    <span className="text-gray-600">·</span>
                    <span>Coach <span className="text-gray-300">{alert.coach_id}</span></span>
                </div>

                {/* 👇 Updated location block */}
                {hasLocation && (
                    <div className="flex items-start gap-2 text-xs text-gray-400">
                        <MapPin className="w-3 h-3 flex-shrink-0 mt-0.5" />
                        <div className="flex flex-col gap-0.5">

                            <a
                                href={`https://maps.google.com/?q=${lat},${lng}`}
                                target="_blank"
                                rel="noreferrer"
                                className="text-blue-400 hover:text-blue-300 underline underline-offset-2"
                            >
                                {lat!.toFixed(5)}, {lng!.toFixed(5)}
                            </a>
                            {address ? (
                                <span className="text-gray-500 leading-snug">{address}</span>
                            ) : (
                                <span className="text-gray-700 italic">Fetching address...</span>
                            )}
                        </div>
                    </div>
                )}
            </div>
        </div>
    );
}