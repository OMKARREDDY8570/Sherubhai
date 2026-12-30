import React from 'react';
import {
  BIOMES,
  HudSnapshot,
  POWER_UP_META,
} from '../game/types';
import {
  DRIFT_CHALLENGE_TARGET,
  TRAFFIC_CHALLENGE_TARGET,
} from '../game/rules';

interface GameHudProps {
  hud: HudSnapshot;
  muted: boolean;
  showTouchControls: boolean;
  onPause: () => void;
  onRestart: () => void;
  onToggleMute: () => void;
  onCycleCamera: () => void;
  onToggleHybrid: () => void;
  onRunnerAction: (action: 'left' | 'right' | 'jump' | 'slide') => void;
  onTouchDrive: (
    control: 'left' | 'right' | 'brake' | 'handbrake' | 'nitro',
    active: boolean,
  ) => void;
}

export const GameHud: React.FC<GameHudProps> = ({
  hud,
  muted,
  showTouchControls,
  onPause,
  onRestart,
  onToggleMute,
  onCycleCamera,
  onToggleHybrid,
  onRunnerAction,
  onTouchDrive,
}) => {
  const biome = BIOMES[hud.biome];
  const isDriving = hud.phase === 'driving';
  const canCallCar = hud.phase === 'running' && (hud.mode === 'free_roam' || hud.vehicleCharge >= 100);

  return (
    <div className="fixed inset-0 z-10 pointer-events-none flex flex-col justify-between p-3 sm:p-5">
      {/* Subtle low-HP peripheral crimson vignette */}
      {hud.health === 1 && hud.mode !== 'free_roam' && (
        <div
          aria-hidden="true"
          className="fixed inset-0 pointer-events-none"
          style={{
            boxShadow: 'inset 0 0 80px rgba(220, 38, 38, 0.45)',
          }}
        />
      )}

      {/* TOP BAR CLUSTERS */}
      <div className="flex items-start justify-between gap-3">
        {/* TOP-LEFT: Vitality Sockets + Hero Score & Coins + Mode Objective */}
        <div className="flex flex-col gap-1.5">
          {/* Vitality Shield Sockets (Hidden in Free Roam) */}
          {hud.mode !== 'free_roam' && (
            <div className="flex items-center gap-1.5" aria-label={`Health ${hud.health} of ${hud.maxHealth}`}>
              {Array.from({ length: hud.maxHealth }).map((_, idx) => {
                const full = idx < hud.health;
                return (
                  <svg key={idx} viewBox="0 0 24 24" className="w-6 h-6" aria-hidden="true">
                    <path
                      d="M12 2L20 5.5V12C20 16.8 16.6 20.6 12 22C7.4 20.6 4 16.8 4 12V5.5L12 2Z"
                      fill={full ? (hud.hasShield ? '#38bdf8' : '#e8ae32') : 'rgba(18, 14, 10, 0.72)'}
                      stroke="#120e09"
                      strokeWidth="2"
                    />
                    {full && (
                      <path d="M12 5L17 7.2V11.8C17 15 14.8 17.6 12 18.7" fill="none" stroke="#fff2c2" strokeWidth="1.5" />
                    )}
                  </svg>
                );
              })}
              {hud.hasShield && (
                <span className="font-hud text-xs font-bold text-[#7dd3fc] hud-stroke-sm ml-1">
                  SHIELD
                </span>
              )}
            </div>
          )}

          {/* Hero Score & Coins */}
          <div className="flex items-baseline gap-4">
            <div className="flex flex-col">
              <span className="text-[10px] font-hud tracking-widest text-[#d6cbb8] hud-stroke-sm uppercase">
                SCORE {hud.multiplier > 1 ? `· ${hud.multiplier}X` : ''}
              </span>
              <span
                data-testid="hud-score"
                className="font-hud font-bold text-2xl sm:text-3xl leading-none text-[#faf5eb] hud-stroke"
              >
                {hud.score.toLocaleString()}
              </span>
            </div>

            <div className="flex flex-col">
              <span className="text-[10px] font-hud tracking-widest text-[#f5c64c] hud-stroke-sm uppercase">
                COINS
              </span>
              <span
                data-testid="hud-coins"
                className="font-hud font-bold text-xl sm:text-2xl leading-none text-[#f7c957] hud-stroke"
              >
                {hud.coinsRun}
              </span>
            </div>
          </div>

          {/* Unboxed Biome & Mode Progress Line */}
          <div className="flex flex-wrap items-center gap-2 text-xs font-hud text-[#f2e8d5] hud-stroke-sm">
            <span className="text-[#f5c64c] font-bold">{biome.name}</span>
            <span aria-hidden="true">·</span>
            <span>{hud.distance}m</span>
            {hud.mode === 'street_race' && (
              <>
                <span aria-hidden="true">·</span>
                <span className="text-[#7dd3fc] font-bold">
                  POS #{hud.racePosition}/4 ({Math.round(hud.raceProgress * 100)}%)
                </span>
              </>
            )}
            {hud.mode === 'traffic_challenge' && (
              <>
                <span aria-hidden="true">·</span>
                <span className="text-[#7dd3fc] font-bold">
                  NEAR-MISS {hud.nearMisses}/{TRAFFIC_CHALLENGE_TARGET} · {hud.challengeTimer}s
                </span>
              </>
            )}
            {hud.mode === 'drift_challenge' && (
              <>
                <span aria-hidden="true">·</span>
                <span className="text-[#fb923c] font-bold">
                  DRIFT {hud.driftScore + hud.currentDrift}/{DRIFT_CHALLENGE_TARGET} · {hud.challengeTimer}s
                </span>
              </>
            )}
          </div>
        </div>

        {/* TOP-RIGHT: Compact Utility Controls + Mini-Map Radar */}
        <div className="flex flex-col items-end gap-2">
          <div className="pointer-events-auto flex items-center gap-1.5">
            {isDriving && (
              <button
                type="button"
                tabIndex={-1}
                onClick={(e) => {
                  e.currentTarget.blur();
                  onCycleCamera();
                }}
                aria-label="Switch Camera View"
                title="Camera [C]"
                className="h-9 px-2.5 rounded-md bg-[#120f0c]/88 border border-[#f0b840]/35 hover:border-[#f0b840] text-[#faf5eb] font-hud text-xs font-bold uppercase cursor-pointer"
              >
                CAM {hud.cameraMode.slice(0, 4)}
              </button>
            )}
            <button
              type="button"
              tabIndex={-1}
              onClick={(e) => {
                e.currentTarget.blur();
                onToggleMute();
              }}
              aria-label={muted ? 'Unmute [M]' : 'Mute [M]'}
              title="Mute [M]"
              className="w-9 h-9 rounded-md bg-[#120f0c]/88 border border-[#f0b840]/35 hover:border-[#f0b840] text-[#faf5eb] flex items-center justify-center cursor-pointer"
            >
              {muted ? (
                <svg viewBox="0 0 24 24" className="w-4 h-4" fill="none" stroke="currentColor" strokeWidth="2">
                  <path d="M11 5L6 9H2v6h4l5 4V5z" />
                  <line x1="23" y1="9" x2="17" y2="15" />
                  <line x1="17" y1="9" x2="23" y2="15" />
                </svg>
              ) : (
                <svg viewBox="0 0 24 24" className="w-4 h-4" fill="none" stroke="currentColor" strokeWidth="2">
                  <path d="M11 5L6 9H2v6h4l5 4V5z" />
                  <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
                </svg>
              )}
            </button>
            <button
              type="button"
              tabIndex={-1}
              onClick={(e) => {
                e.currentTarget.blur();
                onRestart();
              }}
              aria-label="Restart Run [R]"
              title="Restart [R]"
              className="w-9 h-9 rounded-md bg-[#120f0c]/88 border border-[#f0b840]/35 hover:border-[#f0b840] text-[#faf5eb] flex items-center justify-center cursor-pointer"
            >
              <svg viewBox="0 0 24 24" className="w-4 h-4" fill="none" stroke="currentColor" strokeWidth="2">
                <path d="M3 12a9 9 0 1 0 3-6.7L3 8" />
                <path d="M3 3v5h5" />
              </svg>
            </button>
            <button
              type="button"
              tabIndex={-1}
              onClick={(e) => {
                e.currentTarget.blur();
                onPause();
              }}
              aria-label="Pause Game [P]"
              title="Pause [P]"
              className="w-9 h-9 rounded-md bg-[#120f0c]/88 border border-[#f0b840]/35 hover:border-[#f0b840] text-[#faf5eb] flex items-center justify-center cursor-pointer"
            >
              <svg viewBox="0 0 24 24" className="w-4 h-4" fill="currentColor">
                <rect x="6" y="4" width="4" height="16" rx="1" />
                <rect x="14" y="4" width="4" height="16" rx="1" />
              </svg>
            </button>
          </div>

          {/* Compact Road Radar Mini-Map */}
          <div
            aria-label="Highway Mini-Map"
            className="hidden sm:block w-[74px] h-[108px] rounded-md bg-[#110e0b]/84 border border-[#f0b840]/35 relative overflow-hidden"
          >
            {/* 3 Lane guide lines */}
            <div className="absolute inset-y-0 left-1/3 w-px bg-white/15" />
            <div className="absolute inset-y-0 left-2/3 w-px bg-white/15" />
            {/* Traffic & Rival Blips */}
            {hud.minimapBlips.map((b, idx) => {
              const leftPct = 50 + b.x * 40;
              const bottomPct = 14 + b.z * 78;
              return (
                <div
                  key={idx}
                  style={{
                    left: `${Math.max(10, Math.min(90, leftPct))}%`,
                    bottom: `${Math.max(8, Math.min(94, bottomPct))}%`,
                  }}
                  className={`absolute -translate-x-1/2 w-2 h-3 rounded-xs ${
                    b.kind === 'rival' ? 'bg-[#38bdf8]' : 'bg-[#ef4444]'
                  }`}
                />
              );
            })}
            {/* Player Gold Chevron */}
            <div className="absolute bottom-2 left-1/2 -translate-x-1/2 w-2.5 h-3.5 rounded-xs bg-[#f5c64c]" />
          </div>
        </div>
      </div>

      {/* BOTTOM CLUSTER: Dialogue + Active Power-Ups + Speedometer/Hybrid Meter + Mobile Controls */}
      <div className="flex flex-col items-center gap-2">
        {/* Live Drift Bonus Callout */}
        {hud.isDrifting && hud.currentDrift > 15 && (
          <div className="font-hud font-bold text-lg text-[#fb923c] hud-stroke">
            DRIFT +{hud.currentDrift}
          </div>
        )}

        {/* Sheru Bhai Dialogue Line */}
        {hud.dialogueLine && (
          <div className="px-4 py-1.5 rounded-md bg-[#120e0a]/90 border border-[#f0b840]/50 text-[#faf5eb] text-xs sm:text-sm font-medium max-w-md text-center">
            <span className="text-[#f5c64c] font-hud font-bold mr-1.5">SHERU BHAI:</span>
            <span>&ldquo;{hud.dialogueLine}&rdquo;</span>
          </div>
        )}

        {/* Active Power-Up Timers */}
        {hud.activePowerUps.length > 0 && (
          <div className="flex flex-wrap items-center justify-center gap-2">
            {hud.activePowerUps.map((p) => {
              const meta = POWER_UP_META[p.id];
              const pct = Math.max(0, Math.min(100, (p.remaining / p.duration) * 100));
              return (
                <div
                  key={p.id}
                  className="px-2.5 py-1 rounded bg-[#14100c]/90 border border-[#f0b840]/35 flex items-center gap-2"
                >
                  <span className="font-hud text-[11px] font-bold" style={{ color: meta.color }}>
                    {meta.shortLabel}
                  </span>
                  <div className="w-12 h-1.5 bg-white/15 rounded-xs overflow-hidden">
                    <div
                      className="h-full"
                      style={{ width: `${pct}%`, backgroundColor: meta.color }}
                    />
                  </div>
                  <span className="font-hud text-[11px] text-[#e5d9c3]">
                    {p.remaining.toFixed(1)}s
                  </span>
                </div>
              );
            })}
          </div>
        )}

        {/* Primary Bottom Telemetry Cluster */}
        <div className="w-full flex items-end justify-between gap-2">
          {/* Left Mobile Controls (if enabled or touch device) */}
          {showTouchControls ? (
            <div className="pointer-events-auto flex items-center gap-1.5">
              <button
                type="button"
                aria-label="Move Left"
                onPointerDown={() =>
                  isDriving ? onTouchDrive('left', true) : onRunnerAction('left')
                }
                onPointerUp={() => isDriving && onTouchDrive('left', false)}
                onPointerLeave={() => isDriving && onTouchDrive('left', false)}
                className="w-14 h-14 rounded-lg bg-[#14100c]/88 border border-[#f0b840]/45 text-[#faf5eb] font-hud font-bold text-xl active:bg-[#e8ae32] active:text-[#120e09]"
              >
                ◀
              </button>
              <button
                type="button"
                aria-label="Move Right"
                onPointerDown={() =>
                  isDriving ? onTouchDrive('right', true) : onRunnerAction('right')
                }
                onPointerUp={() => isDriving && onTouchDrive('right', false)}
                onPointerLeave={() => isDriving && onTouchDrive('right', false)}
                className="w-14 h-14 rounded-lg bg-[#14100c]/88 border border-[#f0b840]/45 text-[#faf5eb] font-hud font-bold text-xl active:bg-[#e8ae32] active:text-[#120e09]"
              >
                ▶
              </button>
            </div>
          ) : (
            <div className="w-1" />
          )}

          {/* Center Vehicle Instrument Cluster OR Runner Valet Meter */}
          {isDriving ? (
            <div
              data-testid="driving-hud"
              className="px-4 py-2 rounded-lg bg-[#120e0a]/90 border border-[#f0b840]/45 flex items-center gap-4 sm:gap-5"
            >
              {/* Speed & Gear */}
              <div className="flex items-baseline gap-2">
                <span className="font-hud font-bold text-3xl sm:text-4xl leading-none text-[#faf5eb]">
                  {hud.speedKmh}
                </span>
                <div className="flex flex-col leading-tight">
                  <span className="font-hud text-[10px] text-[#d6cbb8]">KM/H</span>
                  <span className="font-hud text-xs font-bold text-[#f5c64c]">G{hud.gear}</span>
                </div>
              </div>

              {/* RPM, Nitro & Fuel Gauges */}
              <div className="flex flex-col gap-1.5 w-32 sm:w-44">
                <div className="flex items-center justify-between text-[10px] font-hud text-[#d6cbb8]">
                  <span>NITRO {hud.nitro}%</span>
                  <span>{hud.engineTemp}°C · {hud.surface.toUpperCase()}</span>
                </div>
                <div className="h-2 bg-white/15 rounded-xs overflow-hidden">
                  <div
                    className="h-full bg-[#38bdf8]"
                    style={{ width: `${hud.nitro}%` }}
                  />
                </div>

                {hud.mode === 'endless_rush' ? (
                  <div className="flex items-center gap-2">
                    <span className="text-[10px] font-hud text-[#f5c64c]">FUEL</span>
                    <div className="flex-1 h-1.5 bg-white/15 rounded-xs overflow-hidden">
                      <div
                        className={`h-full ${hud.fuel < 25 ? 'bg-[#ef4444]' : 'bg-[#f5c64c]'}`}
                        style={{ width: `${hud.fuel}%` }}
                      />
                    </div>
                  </div>
                ) : (
                  <div className="flex items-center gap-2">
                    <span className="text-[10px] font-hud text-[#fb923c]">RPM</span>
                    <div className="flex-1 h-1.5 bg-white/15 rounded-xs overflow-hidden">
                      <div
                        className="h-full bg-[#fb923c]"
                        style={{ width: `${Math.round(hud.rpmRatio * 100)}%` }}
                      />
                    </div>
                  </div>
                )}
              </div>

              {/* Bail / Exit Car Button for Hybrid Modes */}
              {(hud.mode === 'endless_rush' || hud.mode === 'free_roam') && (
                <button
                  type="button"
                  tabIndex={-1}
                  onClick={(e) => {
                    e.currentTarget.blur();
                    onToggleHybrid();
                  }}
                  className="pointer-events-auto px-2.5 py-1.5 rounded bg-[#241c14] hover:bg-[#33271a] border border-[#f0b840]/45 text-[11px] font-hud font-bold text-[#f7c957] cursor-pointer whitespace-nowrap"
                >
                  RUN [E]
                </button>
              )}
            </div>
          ) : (
            <div
              data-testid="runner-hud"
              className="px-4 py-2 rounded-lg bg-[#120e0a]/90 border border-[#f0b840]/40 flex items-center gap-4"
            >
              <div className="flex flex-col gap-1 w-36 sm:w-48">
                <div className="flex items-center justify-between text-[10px] font-hud text-[#e6dac6]">
                  <span>SUPERCAR VALET</span>
                  <span className="text-[#f5c64c] font-bold">{hud.vehicleCharge}%</span>
                </div>
                <div className="h-2 bg-white/15 rounded-xs overflow-hidden">
                  <div
                    className="h-full bg-[#f5c64c]"
                    style={{ width: `${hud.vehicleCharge}%` }}
                  />
                </div>
              </div>

              <button
                type="button"
                tabIndex={-1}
                disabled={!canCallCar}
                onClick={(e) => {
                  e.currentTarget.blur();
                  onToggleHybrid();
                }}
                className={`pointer-events-auto px-3 py-1.5 rounded font-hud text-xs font-bold uppercase whitespace-nowrap transition-colors ${
                  canCallCar
                    ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#120e09] cursor-pointer'
                    : 'bg-white/10 text-[#9e9482] cursor-not-allowed'
                }`}
              >
                DRIVE [V]
              </button>
            </div>
          )}

          {/* Right Mobile Controls (if enabled) */}
          {showTouchControls ? (
            <div className="pointer-events-auto flex items-center gap-1.5">
              {isDriving ? (
                <>
                  <button
                    type="button"
                    aria-label="Handbrake Drift"
                    onPointerDown={() => onTouchDrive('handbrake', true)}
                    onPointerUp={() => onTouchDrive('handbrake', false)}
                    onPointerLeave={() => onTouchDrive('handbrake', false)}
                    className="h-14 px-3 rounded-lg bg-[#14100c]/88 border border-[#fb923c]/60 text-[#fb923c] font-hud font-bold text-xs active:bg-[#fb923c] active:text-[#120e09]"
                  >
                    DRIFT
                  </button>
                  <button
                    type="button"
                    aria-label="Nitro Boost"
                    onPointerDown={() => onTouchDrive('nitro', true)}
                    onPointerUp={() => onTouchDrive('nitro', false)}
                    onPointerLeave={() => onTouchDrive('nitro', false)}
                    className="h-14 px-3 rounded-lg bg-[#14100c]/88 border border-[#38bdf8]/60 text-[#38bdf8] font-hud font-bold text-xs active:bg-[#38bdf8] active:text-[#120e09]"
                  >
                    NITRO
                  </button>
                </>
              ) : (
                <>
                  <button
                    type="button"
                    aria-label="Slide"
                    onPointerDown={() => onRunnerAction('slide')}
                    className="w-14 h-14 rounded-lg bg-[#14100c]/88 border border-[#f0b840]/45 text-[#faf5eb] font-hud font-bold text-xs active:bg-[#e8ae32] active:text-[#120e09]"
                  >
                    SLIDE
                  </button>
                  <button
                    type="button"
                    aria-label="Jump"
                    onPointerDown={() => onRunnerAction('jump')}
                    className="w-14 h-14 rounded-lg bg-[#14100c]/88 border border-[#f0b840]/45 text-[#faf5eb] font-hud font-bold text-xs active:bg-[#e8ae32] active:text-[#120e09]"
                  >
                    JUMP
                  </button>
                </>
              )}
            </div>
          ) : (
            <div className="w-1" />
          )}
        </div>
      </div>
    </div>
  );
};
