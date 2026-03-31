import { RefreshCw } from 'lucide-react';

interface HeaderProps {
  trainId: string;
  timestamp: string;
  onRefresh: () => void;
  isRefreshing: boolean;
}

export function Header({ trainId, timestamp, onRefresh, isRefreshing }: HeaderProps) {
  const formattedTime = new Date(timestamp).toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit'
  });

  return (
    <header className="border-b border-gray-800 bg-black">
      <div className="max-w-7xl mx-auto px-6 py-4">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-white tracking-tight">SmartCoach Admin</h1>
            <div className="flex items-center gap-4 mt-1">
              <p className="text-sm text-gray-400">Train ID: <span className="text-white font-medium">{trainId}</span></p>
              <span className="text-gray-700">•</span>
              <p className="text-sm text-gray-400">Last Updated: <span className="text-white">{formattedTime}</span></p>
            </div>
          </div>
          <button
            onClick={onRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-4 py-2 bg-gray-900 hover:bg-gray-800 border border-gray-800 rounded-lg transition-colors disabled:opacity-50"
          >
            <RefreshCw className={`w-4 h-4 text-gray-400 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span className="text-sm text-gray-300">Refresh</span>
          </button>
        </div>
      </div>
    </header>
  );
}
