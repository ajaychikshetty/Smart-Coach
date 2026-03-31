export function StatusLegend() {
  const statuses = [
    { name: 'NORMAL', color: 'bg-green-500', desc: 'Operating normally' },
    { name: 'CROWDED', color: 'bg-orange-500', desc: 'Crowded conditions' },
    { name: 'OVERCROWDED', color: 'bg-red-500', desc: 'Overcrowded - critical' }
  ];

  return (
    <div className="bg-gray-900 border border-gray-800 rounded-lg p-6">
      <h2 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-4">Status Legend</h2>
      <div className="space-y-3">
        {statuses.map((status) => (
          <div key={status.name} className="flex items-center gap-3">
            <div className={`w-3 h-3 ${status.color} rounded-full`} />
            <div className="flex-1">
              <p className="text-sm font-medium text-white">{status.name}</p>
              <p className="text-xs text-gray-500">{status.desc}</p>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
