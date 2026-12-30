import React from 'react';
import {
  BIOMES,
  BiomeId,
  GAME_MODES,
  GameModeId,
  WeatherId,
} from '../game/types';

interface ModesModalProps {
  selectedMode: GameModeId;
  selectedBiome: BiomeId;
  selectedWeather: WeatherId;
  onSelectMode: (mode: GameModeId) => void;
  onSelectBiome: (biome: BiomeId) => void;
  onSelectWeather: (weather: WeatherId) => void;
  onPlaySelected: () => void;
  onClose: () => void;
}

const WEATHERS: Array<{ id: WeatherId; label: string; detail: string }> = [
  { id: 'sunset', label: 'Golden Sunset', detail: 'Warm coastal glow' },
  { id: 'day', label: 'Bright Day', detail: 'Crisp highway grip' },
  { id: 'night', label: 'Nightlife', detail: 'Lit skyline & lamps' },
  { id: 'monsoon', label: 'Monsoon Rain', detail: 'Wet roads & drift' },
];

export const ModesModal: React.FC<ModesModalProps> = ({
  selectedMode,
  selectedBiome,
  selectedWeather,
  onSelectMode,
  onSelectBiome,
  onSelectWeather,
  onPlaySelected,
  onClose,
}) => {
  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Game Modes and Environments"
      className="fixed inset-0 z-30 bg-black/70 flex items-center justify-center p-4"
    >
      <div className="w-full max-w-2xl max-h-[90vh] overflow-y-auto rounded-xl bg-[#13100c] border border-[#f0b840]/45 p-5 sm:p-6 flex flex-col gap-5">
        <div className="flex items-center justify-between gap-3">
          <div>
            <h2 className="font-display font-bold text-2xl text-[#faf5eb]">
              Game Modes &amp; Indian Worlds
            </h2>
            <p className="text-xs text-[#cfc3ae]">
              Choose your gameplay style, starting Indian boulevard, and weather conditions.
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close Modes"
            className="px-3 py-1.5 rounded-md bg-[#221b14] hover:bg-[#32271c] border border-[#f0b840]/40 text-xs font-hud font-bold text-[#faf5eb] cursor-pointer"
          >
            Close
          </button>
        </div>

        {/* Game Modes */}
        <div>
          <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">SELECT MODE</div>
          <div className="grid sm:grid-cols-2 gap-2.5">
            {GAME_MODES.map((m) => {
              const active = m.id === selectedMode;
              return (
                <button
                  key={m.id}
                  type="button"
                  onClick={() => onSelectMode(m.id)}
                  className={`p-3.5 rounded-lg border text-left transition-colors cursor-pointer ${
                    active
                      ? 'bg-[#241c12] border-[#f0b840]'
                      : 'bg-[#18140f] border-white/10 hover:border-white/25'
                  }`}
                >
                  <div className="font-hud font-bold text-sm text-[#faf5eb]">{m.name}</div>
                  <div className="text-xs text-[#f5c64c] mt-0.5">{m.tagline}</div>
                  <div className="text-xs text-[#c7bca7] mt-1">{m.goalSummary}</div>
                </button>
              );
            })}
          </div>
        </div>

        {/* Starting Indian Environment */}
        <div>
          <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">STARTING ENVIRONMENT</div>
          <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
            {(Object.keys(BIOMES) as BiomeId[]).map((bid) => {
              const b = BIOMES[bid];
              const active = bid === selectedBiome;
              return (
                <button
                  key={bid}
                  type="button"
                  onClick={() => onSelectBiome(bid)}
                  className={`p-2.5 rounded-lg border text-left cursor-pointer ${
                    active
                      ? 'bg-[#241c12] border-[#f0b840]'
                      : 'bg-[#18140f] border-white/10 hover:border-white/25'
                  }`}
                >
                  <div className="font-hud font-bold text-xs text-[#faf5eb]">{b.name}</div>
                  <div className="text-[11px] text-[#c7bca7]">{b.subtitle}</div>
                </button>
              );
            })}
          </div>
        </div>

        {/* Weather & Time of Day */}
        <div>
          <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">LIGHTING &amp; WEATHER</div>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
            {WEATHERS.map((w) => {
              const active = w.id === selectedWeather;
              return (
                <button
                  key={w.id}
                  type="button"
                  onClick={() => onSelectWeather(w.id)}
                  className={`p-2.5 rounded-lg border text-left cursor-pointer ${
                    active
                      ? 'bg-[#241c12] border-[#f0b840]'
                      : 'bg-[#18140f] border-white/10 hover:border-white/25'
                  }`}
                >
                  <div className="font-hud font-bold text-xs text-[#faf5eb]">{w.label}</div>
                  <div className="text-[11px] text-[#c7bca7]">{w.detail}</div>
                </button>
              );
            })}
          </div>
        </div>

        <div className="flex justify-end gap-2 pt-2 border-t border-white/10">
          <button
            type="button"
            onClick={onPlaySelected}
            className="px-6 py-2.5 rounded-lg bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009] font-hud font-bold text-sm uppercase tracking-wider cursor-pointer"
          >
            Launch Mode
          </button>
        </div>
      </div>
    </div>
  );
};
