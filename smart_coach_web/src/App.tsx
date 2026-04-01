import { useEffect, useState } from 'react';
import { Loader2, AlertTriangle } from 'lucide-react';
import { Header } from './components/Header';
import { CoachCard } from './components/CoachCard';
import { AlertsSection } from './components/AlertsSection';
import { GPSInfoCard } from './components/GPSInfoCard';
import { StatusLegend } from './components/StatusLegend';
import type { TrainData } from './types';
import { LiveMapSection } from './components/LiveMapSection';
import { EmergencyAlertsSections } from './components/EmergencyAlertsSections';

const API_URL = 'https://wv1tw7pa6b.execute-api.ap-south-1.amazonaws.com/train/12951';
const REFRESH_INTERVAL = 5000;

function App() {
  const [data, setData] = useState<TrainData | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [isRefreshing, setIsRefreshing] = useState(false);

  const fetchData = async (isManual = false) => {
    if (isManual) setIsRefreshing(true);

    try {
      const response = await fetch(API_URL);
      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }
      const result = await response.json();
      setData(result);
      setError(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to fetch data');
    } finally {
      setLoading(false);
      if (isManual) setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchData();
    const interval = setInterval(() => fetchData(), REFRESH_INTERVAL);
    return () => clearInterval(interval);
  }, []);

  if (loading) {
    return (
      <div className="min-h-screen bg-black flex items-center justify-center">
        <div className="text-center">
          <Loader2 className="w-12 h-12 text-gray-400 animate-spin mx-auto mb-4" />
          <p className="text-gray-400">Loading train data...</p>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="min-h-screen bg-black flex items-center justify-center">
        <div className="text-center max-w-md">
          <AlertTriangle className="w-12 h-12 text-red-500 mx-auto mb-4" />
          <h2 className="text-xl font-semibold text-white mb-2">Connection Error</h2>
          <p className="text-gray-400 mb-6">{error}</p>
          <button
            onClick={() => {
              setLoading(true);
              fetchData();
            }}
            className="px-6 py-2 bg-gray-900 hover:bg-gray-800 border border-gray-800 rounded-lg text-white transition-colors"
          >
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (!data) return null;

  return (
    <div className="min-h-screen bg-black">
      <Header
        trainId={data.train_id}
        timestamp={data.timestamp}
        onRefresh={() => fetchData(true)}
        isRefreshing={isRefreshing}
      />

      <main className="max-w-7xl mx-auto px-6 py-8">
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-6">
          <div className="lg:col-span-2">
            <h2 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-4">
              Coach Status
            </h2>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {data.coaches.map((coach) => (
                <CoachCard key={coach.coach_id} coach={coach} />
              ))}
            </div>
          </div>



          <div className="space-y-6">
            <GPSInfoCard gps={data.gps} />
            <StatusLegend />
          </div>
        </div>
 {/* In the grid — EmergencyAlertsSection now manages its own data, no props needed */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
            <AlertsSection alerts={data.alerts} />
            <EmergencyAlertsSections />   {/* 👈 no props */}
          </div>
       
        <div className="mt-8">
          <h2 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-4">
            Live Journey Map
          </h2>
          <LiveMapSection data={data} />
        </div>
       
      </main>
    </div>
  );
}

export default App;
