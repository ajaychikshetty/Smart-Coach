import { useEffect, useRef, useState, useCallback } from 'react';
import type { TrainData } from '../types';

// ─── Station Data ─────────────────────────────────────────────────────────────
const STATIONS = [
  { name: 'CST',           lat: 18.9400, lng: 72.8347, time: '07:00' },
  { name: 'Masjid',        lat: 18.9470, lng: 72.8363, time: '07:03' },
  { name: 'Sandhurst Road',lat: 18.9543, lng: 72.8390, time: '07:05' },
  { name: 'Byculla',       lat: 18.9716, lng: 72.8362, time: '07:08' },
  { name: 'Chinchpokli',   lat: 18.9784, lng: 72.8367, time: '07:10' },
  { name: 'Currey Road',   lat: 18.9852, lng: 72.8375, time: '07:12' },
  { name: 'Parel',         lat: 18.9921, lng: 72.8381, time: '07:14' },
  { name: 'Dadar',         lat: 19.0178, lng: 72.8428, time: '07:17' },
  { name: 'Matunga',       lat: 19.0271, lng: 72.8470, time: '07:20' },
  { name: 'Sion',          lat: 19.0393, lng: 72.8618, time: '07:23' },
  { name: 'Kurla',         lat: 19.0654, lng: 72.8792, time: '07:27' },
  { name: 'Vidyavihar',    lat: 19.0762, lng: 72.8912, time: '07:30' },
  { name: 'Ghatkopar',     lat: 19.0863, lng: 72.9096, time: '07:33' },
  { name: 'Vikhroli',      lat: 19.1058, lng: 72.9258, time: '07:37' },
  { name: 'Kanjurmarg',    lat: 19.1162, lng: 72.9421, time: '07:40' },
  { name: 'Bhandup',       lat: 19.1452, lng: 72.9470, time: '07:43' },
  { name: 'Nahur',         lat: 19.1616, lng: 72.9495, time: '07:46' },
  { name: 'Mulund',        lat: 19.1726, lng: 72.9591, time: '07:49' },
  { name: 'Thane',         lat: 19.1852, lng: 72.9781, time: '07:55' },
  { name: 'Kalwa',         lat: 19.1965, lng: 73.0021, time: '07:59' },
  { name: 'Mumbra',        lat: 19.1898, lng: 73.0246, time: '08:03' },
  { name: 'Diva',          lat: 19.2055, lng: 73.0527, time: '08:08' },
  { name: 'Kopar',         lat: 19.2178, lng: 73.0820, time: '08:12' },
  { name: 'Dombivli',      lat: 19.2178, lng: 73.0878, time: '08:15' },
  { name: 'Thakurli',      lat: 19.2241, lng: 73.0987, time: '08:18' },
  { name: 'Kalyan',        lat: 19.2403, lng: 73.1305, time: '08:23' },
  { name: 'Vithalwadi',    lat: 19.2544, lng: 73.1490, time: '08:27' },
  { name: 'Ulhasnagar',    lat: 19.2183, lng: 73.1634, time: '08:31' },
  { name: 'Ambernath',     lat: 19.2024, lng: 73.1864, time: '08:36' },
  { name: 'Badlapur',      lat: 19.1603, lng: 73.2355, time: '08:43' },
  { name: 'Vangani',       lat: 19.1000, lng: 73.2881, time: '08:52' },
  { name: 'Shelu',         lat: 19.0603, lng: 73.3243, time: '08:58' },
  { name: 'Neral',         lat: 18.9950, lng: 73.3198, time: '09:05' },
  { name: 'Bhivpuri Road', lat: 18.9686, lng: 73.3365, time: '09:11' },
  { name: 'Karjat',        lat: 18.9167, lng: 73.3167, time: '09:20' },
];

// ─── Helpers ──────────────────────────────────────────────────────────────────
function haversineKm(la1: number, lo1: number, la2: number, lo2: number) {
  const R = 6371;
  const dr = (d: number) => (d * Math.PI) / 180;
  const a =
    Math.sin(dr(la2 - la1) / 2) ** 2 +
    Math.cos(dr(la1)) * Math.cos(dr(la2)) * Math.sin(dr(lo2 - lo1) / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function nearestStation(lat: number, lng: number) {
  let idx = 0, min = Infinity;
  STATIONS.forEach((s, i) => {
    const d = haversineKm(lat, lng, s.lat, s.lng);
    if (d < min) { min = d; idx = i; }
  });
  return { idx, dist: min };
}

function fmtTime(ts: string) {
  const d = new Date(ts);
  return `${d.getHours().toString().padStart(2, '0')}:${d.getMinutes().toString().padStart(2, '0')}`;
}

function distLabel(km: number) {
  return km < 1 ? `${Math.round(km * 1000)} m` : `${km.toFixed(1)} km`;
}

// ─── Canvas painters — all coords are LOGICAL pixels; ctx.scale(dpr,dpr) ─────
function paintGrid(canvas: HTMLCanvasElement, dpr: number) {
  const ctx = canvas.getContext('2d');
  if (!ctx) return;
  const W = canvas.width / dpr;
  const H = canvas.height / dpr;
  ctx.save();
  ctx.scale(dpr, dpr);
  ctx.clearRect(0, 0, W, H);
  ctx.strokeStyle = 'rgba(255,255,255,0.04)';
  ctx.lineWidth = 0.8;
  for (let x = 0; x < W; x += 28) {
    ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, H); ctx.stroke();
  }
  for (let y = 0; y < H; y += 28) {
    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(W, y); ctx.stroke();
  }
  ctx.restore();
}

function paintTrack(
  canvas: HTMLCanvasElement,
  nearIdx: number,
  trainLat: number,
  trainLng: number,
  dpr: number
) {
  const ctx = canvas.getContext('2d');
  if (!ctx) return;
  const W = canvas.width / dpr;
  const H = canvas.height / dpr;
  ctx.save();
  ctx.scale(dpr, dpr);
  ctx.clearRect(0, 0, W, H);

  const lats = STATIONS.map((s) => s.lat);
  const lngs = STATIONS.map((s) => s.lng);
  const minLat = Math.min(...lats), maxLat = Math.max(...lats);
  const minLng = Math.min(...lngs), maxLng = Math.max(...lngs);

  function project(lat: number, lng: number): [number, number] {
    const px = ((lng - minLng) / (maxLng - minLng + 0.0001)) * (W * 0.75) + W * 0.12;
    const py = H - ((lat - minLat) / (maxLat - minLat + 0.0001)) * (H * 0.70) - H * 0.15;
    return [px, py];
  }

  const pts = STATIONS.map((s) => project(s.lat, s.lng));

  // Track segments
  for (let i = 0; i < pts.length - 1; i++) {
    ctx.beginPath();
    ctx.moveTo(pts[i][0], pts[i][1]);
    ctx.lineTo(pts[i + 1][0], pts[i + 1][1]);
    ctx.strokeStyle = i < nearIdx ? 'rgba(0,200,83,0.75)' : 'rgba(255,255,255,0.15)';
    ctx.lineWidth = 3;
    ctx.lineCap = 'round';
    ctx.stroke();
  }

  // Station dots + neighbour labels
  pts.forEach(([px, py], i) => {
    const cur  = i === nearIdx;
    const pass = i < nearIdx;

    if (cur) {
      ctx.beginPath();
      ctx.arc(px, py, 12, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(255,107,43,0.2)';
      ctx.fill();
    }

    ctx.beginPath();
    ctx.arc(px, py, cur ? 7 : 4, 0, Math.PI * 2);
    ctx.fillStyle = cur ? '#FF6B2B' : pass ? '#00C853' : 'rgba(255,255,255,0.25)';
    ctx.fill();

    if (Math.abs(i - nearIdx) <= 2) {
      ctx.font = `${cur ? '700' : '400'} 9px sans-serif`;
      ctx.fillStyle = cur ? '#FF6B2B' : 'rgba(255,255,255,0.6)';
      ctx.textAlign = 'center';
      ctx.fillText(STATIONS[i].name, px, py - (cur ? 22 : 18));
    }
  });

  // GPS dot
  const [tx, ty] = project(trainLat, trainLng);
  ctx.beginPath();
  ctx.arc(tx, ty, 5, 0, Math.PI * 2);
  ctx.fillStyle = '#FF6B2B';
  ctx.fill();

  ctx.restore();
}

// ─── Inline SVG icons (no external deps, no surprise renders) ─────────────────
const TrainIcon = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 2c-4 0-8 .5-8 4v9.5C4 17.43 5.57 19 7.5 19L6 20.5v.5h2.23l2-2H14l2 2H18v-.5L16.5 19c1.93 0 3.5-1.57 3.5-3.5V6c0-3.5-3.58-4-8-4zm0 2c3.51 0 5.5.58 5.93 1H6.07C6.5 4.58 8.49 4 12 4zM6 9V7h12v2H6zm1.5 9c-.83 0-1.5-.67-1.5-1.5S6.67 15 7.5 15s1.5.67 1.5 1.5S8.33 18 7.5 18zm9 0c-.83 0-1.5-.67-1.5-1.5s.67-1.5 1.5-1.5 1.5.67 1.5 1.5-.67 1.5-1.5 1.5z" />
  </svg>
);
const ClockIcon  = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10 10-4.5 10-10S17.5 2 12 2zm.5 5v5.25l4.5 2.67-.75 1.23L11 13V7h1.5z" />
  </svg>
);
const CheckIcon  = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-2 15l-5-5 1.41-1.41L10 14.17l7.59-7.59L19 8l-9 9z" />
  </svg>
);
const WarnIcon   = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm1 15h-2v-2h2v2zm0-4h-2V7h2v6z" />
  </svg>
);
const SpeedIcon  = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M20.38 8.57l-1.23 1.85a8 8 0 0 1-.22 7.58H5.07A8 8 0 0 1 15.58 6.85l1.85-1.23A10 10 0 0 0 3.35 19a2 2 0 0 0 1.72 1h13.85a2 2 0 0 0 1.74-1 10 10 0 0 0-.27-10.44zm-9.79 6.84a2 2 0 0 0 2.83 0l5.66-8.49-8.49 5.66a2 2 0 0 0 0 2.83z" />
  </svg>
);
const PeopleIcon = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M16 11c1.66 0 2.99-1.34 2.99-3S17.66 5 16 5c-1.66 0-3 1.34-3 3s1.34 3 3 3zm-8 0c1.66 0 2.99-1.34 2.99-3S9.66 5 8 5C6.34 5 5 6.34 5 8s1.34 3 3 3zm0 2c-2.33 0-7 1.17-7 3.5V19h14v-2.5c0-2.33-4.67-3.5-7-3.5zm8 0c-.29 0-.62.02-.97.05 1.16.84 1.97 1.97 1.97 3.45V19h6v-2.5c0-2.33-4.67-3.5-7-3.5z" />
  </svg>
);
const BarIcon    = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M5 9.2h3V19H5V9.2zM10.6 5h2.8v14h-2.8V5zM16.2 13h2.8v6h-2.8v-6z" />
  </svg>
);
const PinIcon    = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z" />
  </svg>
);
const GlobeIcon  = ({ className }: { className?: string }) => (
  <svg className={className} viewBox="0 0 24 24" fill="currentColor">
    <path d="M12 8c-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4-1.79-4-4-4zm8.94 3c-.46-4.17-3.77-7.48-7.94-7.94V1h-2v2.06C6.83 3.52 3.52 6.83 3.06 11H1v2h2.06c.46 4.17 3.77 7.48 7.94 7.94V23h2v-2.06c4.17-.46 7.48-3.77 7.94-7.94H23v-2h-2.06z" />
  </svg>
);

// ─── Chip & stat card ─────────────────────────────────────────────────────────
function InfoChip({ color, children }: { color: string; children: React.ReactNode }) {
  return (
    <span
      className="inline-flex items-center gap-1 px-2 py-1 rounded-full text-[11px] font-bold"
      style={{ background: `${color}1A`, border: `0.5px solid ${color}4D`, color }}
    >
      {children}
    </span>
  );
}

function StatCard({ icon, value, label, color }: {
  icon: React.ReactNode; value: string; label: string; color: string;
}) {
  return (
    <div className="flex flex-col items-center py-3 px-2 rounded-2xl border border-white/[0.07] bg-[#14141C]">
      <div className="w-8 h-8 rounded-lg flex items-center justify-center mb-2" style={{ background: `${color}1A` }}>
        <span style={{ color }}>{icon}</span>
      </div>
      <span className="text-base font-black" style={{ color }}>{value}</span>
      <span className="text-[10px] text-white/40 mt-0.5">{label}</span>
    </div>
  );
}

// ─── Main component ───────────────────────────────────────────────────────────
interface Props { data: TrainData }

export function LiveMapSection({ data }: Props) {
  const gridRef  = useRef<HTMLCanvasElement>(null);
  const trackRef = useRef<HTMLCanvasElement>(null);
  const heroRef  = useRef<HTMLDivElement>(null);
  const [expanded, setExpanded] = useState(false);
  const [pulse, setPulse]       = useState(false);

  const lat = data.gps.latitude;
  const lng = data.gps.longitude;
  const { idx: nearIdx, dist } = nearestStation(lat, lng);
  const station    = STATIONS[nearIdx];
  const dl         = distLabel(dist);
  const alertCount = data.alerts.length;
  const totalPax   = Math.round(data.coaches.reduce((s, c) => s + (c.crowd_estimate ?? 0), 0));
  const avgOcc     = data.coaches.length
    ? Math.round(data.coaches.reduce((s, c) => s + (c.occupancy_percent ?? 0), 0) / data.coaches.length)
    : 0;
  const progress = nearIdx / (STATIONS.length - 1);

  // Pulse ticker
  useEffect(() => {
    const id = setInterval(() => setPulse((p) => !p), 800);
    return () => clearInterval(id);
  }, []);

  // Canvas draw — ResizeObserver fires after real layout dimensions exist
  const redraw = useCallback(() => {
    const hero  = heroRef.current;
    const grid  = gridRef.current;
    const track = trackRef.current;
    if (!hero || !grid || !track) return;
    const dpr = window.devicePixelRatio || 1;
    const W   = hero.clientWidth;
    const H   = hero.clientHeight;
    if (W === 0 || H === 0) return;
    [grid, track].forEach((c) => {
      c.width        = W * dpr;
      c.height       = H * dpr;
      c.style.width  = `${W}px`;
      c.style.height = `${H}px`;
    });
    paintGrid(grid, dpr);
    paintTrack(track, nearIdx, lat, lng, dpr);
  }, [nearIdx, lat, lng]);

  useEffect(() => {
    const hero = heroRef.current;
    if (!hero) return;
    const ro = new ResizeObserver(() => redraw());
    ro.observe(hero);
    redraw();
    return () => ro.disconnect();
  }, [redraw]);

  // Timeline window
  const wStart  = expanded ? 0 : Math.max(0, nearIdx - 2);
  const wEnd    = expanded ? STATIONS.length - 1 : Math.min(STATIONS.length - 1, nearIdx + 4);
  const visible = STATIONS.slice(wStart, wEnd + 1);

  return (
    <div className="rounded-2xl overflow-hidden border border-white/[0.07] bg-[#0A0A0F]">

      {/* MAP HERO */}
      <div
        ref={heroRef}
        className="relative h-72 overflow-hidden"
        style={{ background: 'linear-gradient(135deg,#0D0D1A 0%,#0F2040 50%,#0A1628 100%)' }}
      >
        <canvas ref={gridRef}  className="absolute inset-0 pointer-events-none" />
        <canvas ref={trackRef} className="absolute inset-0 pointer-events-none" />

        {/* Fade into body */}
        <div
          className="absolute bottom-0 left-0 right-0 h-20 pointer-events-none"
          style={{ background: 'linear-gradient(to bottom,transparent,#0A0A0F)' }}
        />

        {/* LIVE badge */}
        <div
          className="absolute top-4 right-4 flex items-center gap-1.5 px-3 py-1.5 rounded-full text-[11px] font-bold tracking-widest select-none"
          style={{ background: 'rgba(0,200,83,0.12)', border: '0.5px solid rgba(0,200,83,0.35)', color: '#00C853' }}
        >
          <span className="w-1.5 h-1.5 rounded-full bg-[#00C853]" style={{ animation: 'livePulse 1.6s ease-in-out infinite' }} />
          LIVE TRACKING
        </div>

        {/* Train pill */}
        <div className="absolute bottom-20 left-1/2 -translate-x-1/2 flex flex-col items-center pointer-events-none">
          <div
            className="flex items-center gap-1.5 px-3.5 py-2 rounded-full text-[12px] font-black text-white whitespace-nowrap"
            style={{
              background: '#FF6B2B',
              boxShadow: '0 4px 20px rgba(255,107,43,0.5)',
              transform: `scale(${pulse ? 1.04 : 0.97})`,
              transition: 'transform 0.4s ease',
            }}
          >
            <TrainIcon className="w-3.5 h-3.5" />
            TRAIN {data.train_id} · {Math.round(data.gps.speed_kmph ?? 0)} km/h
          </div>
          <div className="w-0.5 h-2.5 bg-orange-500/60" />
          <div className="w-2 h-2 rounded-full bg-[#FF6B2B]" />
        </div>
      </div>

      {/* BODY */}
      <div className="p-5 flex flex-col gap-4">

        {/* Identity card */}
        <div className="rounded-2xl border border-white/[0.07] bg-[#14141C] p-4">
          <div className="flex items-center gap-3.5">
            <div
              className="w-14 h-14 rounded-2xl flex items-center justify-center flex-shrink-0"
              style={{ background: 'linear-gradient(135deg,#1A1A2E,#0F3460)', boxShadow: '0 4px 16px rgba(41,121,255,0.3)' }}
            >
              <TrainIcon className="w-7 h-7 text-white" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-xl font-black tracking-wide">TRAIN {data.train_id}</div>
              <div className="text-xs text-white/45 mt-0.5">Mumbai Central Line · CST → Kasara</div>
              <div className="flex items-center gap-2 mt-2 flex-wrap">
                <InfoChip color="#2979FF"><ClockIcon className="w-2.5 h-2.5" />{fmtTime(data.timestamp)}</InfoChip>
                {alertCount > 0
                  ? <InfoChip color="#E53935"><WarnIcon className="w-2.5 h-2.5" />{alertCount} Alert{alertCount > 1 ? 's' : ''}</InfoChip>
                  : <InfoChip color="#00C853"><CheckIcon className="w-2.5 h-2.5" />All Clear</InfoChip>
                }
              </div>
            </div>
          </div>
        </div>

        {/* Stats row */}
        <div className="grid grid-cols-4 gap-2.5">
          <StatCard icon={<SpeedIcon  className="w-3.5 h-3.5" />} value={`${Math.round(data.gps.speed_kmph ?? 0)}`} label="km/h"    color="#00C853" />
          <StatCard icon={<PeopleIcon className="w-3.5 h-3.5" />} value={`${totalPax}`}                             label="Riders"   color="#2979FF" />
          <StatCard icon={<BarIcon    className="w-3.5 h-3.5" />} value={`${avgOcc}%`}                              label="Avg Occ." color="#FF6B2B" />
          <StatCard icon={<TrainIcon  className="w-3.5 h-3.5" />} value={`${data.coaches.length}`}                  label="Coaches"  color="#9C27B0" />
        </div>

        {/* Nearest station */}
        <div
          className="flex items-center gap-3.5 p-4 rounded-2xl"
          style={{ background: 'linear-gradient(90deg,rgba(255,107,43,0.1),rgba(255,107,43,0.03))', border: '0.5px solid rgba(255,107,43,0.3)' }}
        >
          <div
            className="w-12 h-12 rounded-full flex items-center justify-center flex-shrink-0 transition-all duration-500"
            style={{ background: `rgba(255,107,43,${pulse ? 0.18 : 0.08})`, border: '2px solid rgba(255,107,43,0.4)' }}
          >
            <PinIcon className="w-5 h-5 text-[#FF6B2B]" />
          </div>
          <div className="flex-1 min-w-0">
            <div className="text-[11px] text-white/45 font-semibold tracking-wide">Nearest Station</div>
            <div className="text-[19px] font-black mt-0.5 truncate">{station.name}</div>
            <div className="flex items-center gap-1 text-[11px] text-white/40 mt-1">
              <GlobeIcon className="w-2.5 h-2.5 flex-shrink-0" />
              {lat.toFixed(4)}°N, {lng.toFixed(4)}°E
            </div>
          </div>
          <div className="flex flex-col items-end gap-1 flex-shrink-0">
            <div
              className="px-3 py-1.5 rounded-full text-[13px] font-black text-white"
              style={{ background: '#FF6B2B', boxShadow: '0 2px 10px rgba(255,107,43,0.4)' }}
            >
              {dl}
            </div>
            <div className="text-[11px] text-white/40">away</div>
          </div>
        </div>

        {/* Journey timeline */}
        <div className="rounded-2xl border border-white/[0.07] bg-[#14141C] p-5">

          {/* Header — custom inline SVG route icon, NOT lucide */}
          <div className="flex items-center gap-2 mb-4">
            <svg width="18" height="18" viewBox="0 0 18 18" fill="none" className="flex-shrink-0">
              <circle cx="3"  cy="15" r="2.2" fill="#FF6B2B" />
              <circle cx="15" cy="3"  r="2.2" fill="#FF6B2B" />
              <path d="M3 12.5V7a4 4 0 0 1 4-4h4.5" stroke="#FF6B2B" strokeWidth="1.8" strokeLinecap="round" />
            </svg>
            <span className="text-[15px] font-black flex-1">Journey Timeline</span>
            <button
              onClick={() => setExpanded((e) => !e)}
              className="flex items-center gap-1 px-2.5 py-1 rounded-full text-[11px] font-bold hover:opacity-75 transition-opacity"
              style={{ background: 'rgba(255,107,43,0.1)', border: '0.5px solid rgba(255,107,43,0.3)', color: '#FF6B2B' }}
            >
              {expanded ? 'Collapse' : 'All Stations'}
              <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor">
                {expanded ? <path d="M7 14l5-5 5 5z" /> : <path d="M7 10l5 5 5-5z" />}
              </svg>
            </button>
          </div>

          {/* Progress bar */}
          <div className="mb-5">
            <div className="flex justify-between text-[11px] text-white/40 mb-1.5">
              <span>{STATIONS[0].name}</span>
              <span>{STATIONS[STATIONS.length - 1].name}</span>
            </div>
            <div className="relative h-1.5 rounded-full overflow-visible" style={{ background: 'rgba(255,255,255,0.08)' }}>
              <div
                className="h-full rounded-full transition-all duration-500"
                style={{ width: `${(progress * 100).toFixed(1)}%`, background: '#FF6B2B' }}
              />
              <div
                className="absolute top-1/2 w-2.5 h-2.5 rounded-full -translate-y-1/2 -translate-x-1/2 transition-all duration-500"
                style={{
                  left: `${(progress * 100).toFixed(1)}%`,
                  background: '#FF6B2B',
                  border: '2px solid #14141C',
                  boxShadow: '0 0 6px rgba(255,107,43,0.5)',
                }}
              />
            </div>
            <div className="text-[11px] text-white/40 mt-1.5">
              {(progress * 100).toFixed(0)}% of journey complete · {STATIONS.length - nearIdx - 1} stations remaining
            </div>
          </div>

          {/* Station rows */}
          {visible.map((s, i) => {
            const gi   = wStart + i;
            const cur  = gi === nearIdx;
            const pass = gi < nearIdx;
            return (
              <div key={`${s.name}-${gi}`} className="flex">
                <div className="w-7 flex flex-col items-center flex-shrink-0">
                  <div className="h-[18px] flex items-center justify-center">
                    <div
                      className="rounded-full transition-all duration-300"
                      style={{
                        width:       cur ? 14 : 10,
                        height:      cur ? 14 : 10,
                        background:  cur ? '#FF6B2B' : pass ? '#00C853' : 'transparent',
                        border:      `2px solid ${cur ? '#FF6B2B' : pass ? '#00C853' : 'rgba(255,255,255,0.1)'}`,
                        boxShadow:   cur ? `0 0 0 ${pulse ? 5 : 0}px rgba(255,107,43,0.2)` : 'none',
                      }}
                    />
                  </div>
                  {gi < STATIONS.length - 1 && (
                    <div
                      className="flex-1 w-0.5 min-h-[24px]"
                      style={{ background: pass ? 'rgba(0,200,83,0.35)' : 'rgba(255,255,255,0.08)' }}
                    />
                  )}
                </div>
                <div className="flex-1 pb-5 pl-2.5 flex items-start justify-between">
                  <span
                    className="text-sm"
                    style={{
                      fontWeight: cur ? 800 : 500,
                      color: cur ? '#FF6B2B' : pass ? '#fff' : 'rgba(255,255,255,0.4)',
                    }}
                  >
                    {s.name}
                  </span>
                  <div className="flex items-center gap-2 flex-shrink-0">
                    {cur && (
                      <span
                        className="text-[9px] font-black tracking-widest px-2 py-0.5 rounded-lg"
                        style={{ background: 'rgba(255,107,43,0.15)', color: '#FF6B2B' }}
                      >
                        HERE
                      </span>
                    )}
                    <span className="text-[13px] font-semibold" style={{ color: cur ? '#FF6B2B' : 'rgba(255,255,255,0.4)' }}>
                      {s.time}
                    </span>
                  </div>
                </div>
              </div>
            );
          })}

          {/* More stations */}
          {!expanded && wEnd < STATIONS.length - 1 && (
            <button
              onClick={() => setExpanded(true)}
              className="text-[12px] font-semibold text-[#FF6B2B] hover:opacity-75 transition-opacity pl-9 mt-0.5"
            >
              {STATIONS.length - wEnd - 1} more stations →
            </button>
          )}
        </div>
      </div>

      <style>{`
        @keyframes livePulse {
          0%, 100% { transform: scale(1); opacity: 1; }
          50%       { transform: scale(1.35); opacity: 0.5; }
        }
      `}</style>
    </div>
  );
}