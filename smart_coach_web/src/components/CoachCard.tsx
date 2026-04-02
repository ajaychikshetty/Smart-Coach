import { Users, AlertTriangle, CheckCircle, Zap, Activity } from 'lucide-react';
import type { TrainData, Coach, Alert } from '../types';

// ── Constants ──────────────────────────────────────────────────────────────────
const HARDCODED_COACH_IDS = ['C1', 'C2', 'C3'] as const;

// ── Color helpers ──────────────────────────────────────────────────────────────
function occupancyColor(pct: number, isOvercrowded: boolean) {
  if (isOvercrowded || pct >= 90)
    return { text: 'text-red-400', bar: 'bg-red-500' };
  if (pct >= 70)
    return { text: 'text-orange-400', bar: 'bg-orange-500' };
  return { text: 'text-emerald-400', bar: 'bg-emerald-500' };
}

// ── Stat Cell ──────────────────────────────────────────────────────────────────
function StatCell({
  icon, label, value, color,
  dividerRight = false,
  dividerBottom = false,
}: {
  icon: React.ReactNode;
  label: string;
  value: string;
  color: string;
  dividerRight?: boolean;
  dividerBottom?: boolean;
}) {
  return (
    <div
      className={`px-3 py-2
        ${dividerRight ? 'border-r border-white/5' : ''}
        ${dividerBottom ? 'border-b border-white/5' : ''}`}
    >
      <div className="flex items-center gap-2">
        <span className={color}>{icon}</span>
        <div className="min-w-0">
          <p className="text-[10px] text-white/30 mb-0.5">{label}</p>
          <p className={`text-[13px] font-black ${color} truncate`}>{value}</p>
        </div>
      </div>
    </div>
  );
}

// ── Waiting Slot ───────────────────────────────────────────────────────────────
function WaitingSlot({ coachId }: { coachId: string }) {
  return (
    <div className="relative rounded-2xl border border-white/[0.08] bg-[#0f0f17] overflow-hidden">
      <div
        className="absolute inset-0 opacity-[0.03]"
        style={{
          backgroundImage:
            'linear-gradient(#fff 1px, transparent 1px), linear-gradient(90deg, #fff 1px, transparent 1px)',
          backgroundSize: '24px 24px',
        }}
      />
      <div className="relative p-5">
        {/* Header */}
        <div className="flex items-center justify-between mb-5">
          <div className="flex items-center gap-3">
            <div className="w-11 h-11 rounded-xl bg-white/5 border border-white/10 flex items-center justify-center">
              <span className="text-sm font-black text-white/30 tracking-tight">{coachId}</span>
            </div>
            <div>
              <h3 className="text-[15px] font-bold text-white/40">Coach {coachId}</h3>
              <p className="text-xs text-white/20 mt-0.5">No data received yet</p>
            </div>
          </div>
          <span className="px-2.5 py-1 rounded-full text-[10px] font-black tracking-widest bg-white/5 border border-white/10 text-white/25">
            PENDING
          </span>
        </div>

        {/* 2×2 stat grid — dashes */}
        <div className="rounded-xl bg-white/[0.03] border border-white/5 p-4 mb-4">
          <div className="grid grid-cols-2">
            <StatCell icon={<Users size={15} />}         label="Passengers" value="—" color="text-blue-400/30"   dividerRight dividerBottom />
            <StatCell icon={<Activity size={15} />}      label="Occupancy"  value="—" color="text-orange-400/30" dividerBottom />
            <StatCell icon={<CheckCircle size={15} />}   label="Status"     value="—" color="text-white/20"      dividerRight />
            <StatCell icon={<AlertTriangle size={15} />} label="Alerts"     value="—" color="text-white/20" />
          </div>
        </div>

        {/* Waiting indicator */}
        <div className="flex items-center justify-center gap-2.5 py-3.5 rounded-xl bg-white/[0.03] border border-white/5">
          <span className="relative flex h-2 w-2">
            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-white/20 opacity-75" />
            <span className="relative inline-flex rounded-full h-2 w-2 bg-white/20" />
          </span>
          <span className="text-[13px] font-semibold text-white/25">Waiting for data...</span>
        </div>
      </div>
    </div>
  );
}

// ── Live Coach Slot ────────────────────────────────────────────────────────────
function LiveSlot({ coach, alerts }: { coach: Coach; alerts: Alert[] }) {
  const isOvercrowded = coach.status === 'OVERCROWDED';
  const occupancyPct = Math.min(Math.round(coach.crowd_estimate), 100);
  const colors = occupancyColor(occupancyPct, isOvercrowded);
  const hasAlert = isOvercrowded || alerts.length > 0;

  return (
    <div
      className={`relative rounded-2xl border overflow-hidden transition-all duration-300 hover:scale-[1.01] cursor-pointer
        ${hasAlert
          ? 'border-red-500/40 bg-[#130a0a]'
          : 'border-white/[0.08] bg-[#0f0f17] hover:border-white/[0.15]'}`}
    >
      {hasAlert && (
        <div className="absolute inset-0 bg-gradient-to-br from-red-500/5 to-transparent pointer-events-none" />
      )}
      <div
        className="absolute inset-0 opacity-[0.03]"
        style={{
          backgroundImage:
            'linear-gradient(#fff 1px, transparent 1px), linear-gradient(90deg, #fff 1px, transparent 1px)',
          backgroundSize: '24px 24px',
        }}
      />

      <div className="relative p-5">
        {/* Header */}
        <div className="flex items-center justify-between mb-5">
          <div className="flex items-center gap-3">
            <div
              className={`w-11 h-11 rounded-xl flex items-center justify-center border
                ${hasAlert
                  ? 'bg-red-500/15 border-red-500/40'
                  : 'bg-blue-500/10 border-blue-500/25'}`}
            >
              <span className={`text-sm font-black tracking-tight ${hasAlert ? 'text-red-400' : 'text-blue-400'}`}>
                {coach.coach_id}
              </span>
            </div>
            <div>
              <h3 className="text-[15px] font-bold text-white">Coach {coach.coach_id}</h3>
              <p className="text-xs text-white/40 mt-0.5">
                {Math.round(coach.crowd_estimate)} riders · {coach.status}
              </p>
            </div>
          </div>
          <span
            className={`px-2.5 py-1 rounded-full text-[10px] font-black tracking-widest border
              ${hasAlert
                ? 'bg-red-500/10 border-red-500/30 text-red-400'
                : 'bg-emerald-500/10 border-emerald-500/30 text-emerald-400'}`}
          >
            {hasAlert ? 'ALERT' : 'SAFE'}
          </span>
        </div>

        {/* 2×2 stat grid */}
        <div className="rounded-xl bg-white/[0.03] border border-white/5 p-4 mb-4">
          <div className="grid grid-cols-2">
            <StatCell
              icon={<Users size={15} />}
              label="Passengers"
              value={String(Math.round(coach.crowd_estimate))}
              color="text-blue-400"
              dividerRight dividerBottom
            />
            <StatCell
              icon={<Activity size={15} />}
              label="Occupancy"
              value={`${occupancyPct}%`}
              color="text-orange-400"
              dividerBottom
            />
            <StatCell
              icon={isOvercrowded ? <AlertTriangle size={15} /> : <CheckCircle size={15} />}
              label="Status"
              value={coach.status}
              color={isOvercrowded ? 'text-red-400' : 'text-emerald-400'}
              dividerRight
            />
            <StatCell
              icon={<Zap size={15} />}
              label="Alerts"
              value={String(alerts.length)}
              color={alerts.length > 0 ? 'text-red-400' : 'text-emerald-400'}
            />
          </div>
        </div>

        {/* Occupancy bar */}
        <div className="space-y-1.5">
          <div className="flex justify-between items-center">
            <span className="text-[11px] text-white/40 font-medium">Occupancy</span>
            <span className={`text-[11px] font-bold ${colors.text}`}>{occupancyPct}%</span>
          </div>
          <div className="w-full h-2 rounded-full bg-white/5 overflow-hidden">
            <div
              className={`h-full rounded-full transition-all duration-700 ${colors.bar}`}
              style={{ width: `${occupancyPct}%` }}
            />
          </div>
        </div>

        {/* Alert chips */}
        {alerts.length > 0 && (
          <div className="flex flex-wrap gap-2 mt-4">
            {alerts.map((a, i) => (
              <span
                key={i}
                className="flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-orange-500/10 border border-orange-500/30 text-orange-400"
              >
                <AlertTriangle size={11} />
                {a.type}
              </span>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

// ── Alert Banner ───────────────────────────────────────────────────────────────
function AlertBanner({ count }: { count: number }) {
  return (
    <div className="flex items-center gap-3 px-4 py-3 rounded-xl bg-red-500/10 border border-red-500/30 mb-4">
      <AlertTriangle size={18} className="text-red-400 shrink-0" />
      <p className="text-sm font-bold text-red-400">
        {count} coach{count > 1 ? 'es require' : ' requires'} immediate attention
      </p>
    </div>
  );
}

// ── Main CoachGrid Component ───────────────────────────────────────────────────
interface CoachGridProps {
  data: TrainData;
}

export function CoachGrid({ data }: CoachGridProps) {
  // Slot coaches into C1/C2/C3 map — mirrors Flutter _ingestApiData
  const coachDataMap: Record<string, Coach> = {};
  const coachAlertsMap: Record<string, Alert[]> = {};

  data.coaches.forEach(c => {
    if ((HARDCODED_COACH_IDS as readonly string[]).includes(c.coach_id)) {
      coachDataMap[c.coach_id] = c;
      console.log(`✅ Slotted: ${c.coach_id} | ${c.status} | ${c.crowd_estimate}`);
    } else {
      console.warn(`⚠️ Skipped (ID mismatch): "${c.coach_id}"`);
    }
  });

  data.alerts.forEach(a => {
    if ((HARDCODED_COACH_IDS as readonly string[]).includes(a.coach_id)) {
      if (!coachAlertsMap[a.coach_id]) coachAlertsMap[a.coach_id] = [];
      coachAlertsMap[a.coach_id].push(a);
    }
  });

  const activeAlertCount = Object.values(coachAlertsMap).reduce((s, l) => s + l.length, 0);

  return (
    <div>
      {activeAlertCount > 0 && <AlertBanner count={activeAlertCount} />}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {HARDCODED_COACH_IDS.map(id => {
          const coach = coachDataMap[id];
          const alerts = coachAlertsMap[id] ?? [];
          return coach
            ? <LiveSlot key={id} coach={coach} alerts={alerts} />
            : <WaitingSlot key={id} coachId={id} />;
        })}
      </div>
    </div>
  );
}