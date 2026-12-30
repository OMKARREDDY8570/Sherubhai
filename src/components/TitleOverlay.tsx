import React from 'react';
import {
  BIOMES,
  BiomeId,
  GAME_MODES,
  GameModeId,
  SaveData,
  WeatherId,
} from '../game/types';

interface TitleOverlayProps {
  save: SaveData;
  selectedMode: GameModeId;
  selectedBiome: BiomeId;
  selectedWeather: WeatherId;
  canClaimDaily: boolean;
  onStart: () => void;
  onOpenGarage: () => void;
  onOpenModes: () => void;
  onOpenMissions: () => void;
  onOpenSettings: () => void;
  onToggleMute: () => void;
}

export const TitleOverlay: React.FC<TitleOverlayProps> = ({
  save,
  selectedMode,
  selectedBiome,
  selectedWeather,
  canClaimDaily,
  onStart,
  onOpenGarage,
  onOpenModes,
  onOpenMissions,
  onOpenSettings,
  onToggleMute,
}) => {
  const modeInfo = GAME_MODES.find((m) => m.id === selectedMode) ?? GAME_MODES[0];
  const biomeInfo = BIOMES[selectedBiome];

  return (
    <div className="fixed inset-0 z-10 pointer-events-none flex flex-col justify-between p-4 sm:p-8 lg:p-10">
      {/* Desktop left-side scrim for crisp typography over coastal horizon */}
      <div
        aria-hidden="true"
        className="hidden sm:block fixed inset-y-0 left-0 w-full max-w-[560px] pointer-events-none"
        style={{
          background:
            'linear-gradient(90deg, rgba(10, 8, 6, 0.84) 0%, rgba(10, 8, 6, 0.56) 62%, rgba(10, 8, 6, 0) 100%)',
        }}
      />
      {/* Mobile bottom-up scrim leaving upper 50% completely clear for Sheru Bhai & supercar */}
      <div
        aria-hidden="true"
        className="sm:hidden fixed inset-x-0 bottom-0 h-[56%] pointer-events-none"
        style={{
          background:
            'linear-gradient(0deg, rgba(10, 8, 6, 0.92) 0%, rgba(10, 8, 6, 0.72) 65%, rgba(10, 8, 6, 0) 100%)',
        }}
      />

      {/* Top Row: Coin Bank & Utility Buttons */}
      <div className="relative z-10 flex items-center justify-between gap-4">
        <div className="flex items-center gap-4 text-sm text-[#e9dfc8]">
          <div className="flex items-center gap-2 font-hud font-bold text-base sm:text-lg text-[#f7c957] hud-stroke-sm">
            <svg viewBox="0 0 24 24" className="w-5 h-5 shrink-0" aria-hidden="true">
              <circle cx="12" cy="12" r="10" fill="#d99a1e" stroke="#181209" strokeWidth="2" />
              <circle cx="12" cy="12" r="6.8" fill="#f7cf61" />
              <path d="M12 7.5L13.6 11H16.8L14.2 13L15.1 16.5L12 14.4L8.9 16.5L9.8 13L7.2 11H10.4Z" fill="#9a6408" />
            </svg>
            <span data-testid="bank-coins">{save.coins.toLocaleString()}</span>
          </div>
          {save.bestScore > 0 && (
            <div className="hidden sm:flex items-center gap-1.5 text-xs text-[#d6cbb8] font-hud">
              <span>BEST</span>
              <span className="text-[#faf5eb] font-bold">{save.bestScore.toLocaleString()}</span>
            </div>
          )}
        </div>

        <div className="pointer-events-auto flex items-center gap-2">
          <button
            type="button"
            onClick={onToggleMute}
            aria-label={save.settings.muted ? 'Unmute audio' : 'Mute audio'}
            className="w-11 h-11 rounded-lg bg-[#120f0c]/90 border border-[#f0b840]/35 text-[#f7e7c4] hover:border-[#f0b840] hover:bg-[#1e1812] transition-colors flex items-center justify-center cursor-pointer"
          >
            {save.settings.muted ? (
              <svg viewBox="0 0 24 24" className="w-5 h-5" fill="none" stroke="currentColor" strokeWidth="2">
                <path d="M11 5L6 9H2v6h4l5 4V5z" />
                <line x1="23" y1="9" x2="17" y2="15" />
                <line x1="17" y1="9" x2="23" y2="15" />
              </svg>
            ) : (
              <svg viewBox="0 0 24 24" className="w-5 h-5" fill="none" stroke="currentColor" strokeWidth="2">
                <path d="M11 5L6 9H2v6h4l5 4V5z" />
                <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
                <path d="M19.07 4.93a10 10 0 0 1 0 14.14" />
              </svg>
            )}
          </button>
          <button
            type="button"
            onClick={onOpenSettings}
            aria-label="Open Settings"
            className="w-11 h-11 rounded-lg bg-[#120f0c]/90 border border-[#f0b840]/35 text-[#f7e7c4] hover:border-[#f0b840] hover:bg-[#1e1812] transition-colors flex items-center justify-center cursor-pointer"
          >
            <svg viewBox="0 0 24 24" className="w-5 h-5" fill="none" stroke="currentColor" strokeWidth="2">
              <circle cx="12" cy="12" r="3" />
              <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z" />
            </svg>
          </button>
        </div>
      </div>

      {/* Left-Anchored (Desktop) / Bottom-Anchored (Mobile) Hero Title Emblem & Primary Actions */}
      <div className="relative z-10 max-w-md mt-auto sm:my-auto mb-3 sm:mb-auto flex flex-col items-start gap-4 sm:gap-6">
        {/* Bespoke Inline SVG White Lion Billionaire Crest & Title Lockup */}
        <div className="flex flex-col items-start">
          <svg
            viewBox="0 0 380 128"
            className="w-[285px] sm:w-[370px] h-auto"
            role="img"
            aria-label="Sheru Bhai: The Billionaire Rush"
          >
            {/* Heraldic Lion Emblem */}
            <g transform="translate(8, 12)">
              <polygon
                points="38,2 70,18 70,62 38,84 6,62 6,18"
                fill="#15120d"
                stroke="#f0b840"
                strokeWidth="3"
              />
              {/* Crown */}
              <path d="M22,22 L28,12 L38,19 L48,12 L54,22 Z" fill="#f5c64c" />
              {/* Stylized White Lion Head + Shades */}
              <circle cx="38" cy="46" r="18" fill="#f4efe6" stroke="#d9a536" strokeWidth="2" />
              <rect x="23" y="38" width="13" height="8" rx="2" fill="#0d0e12" stroke="#f0b840" strokeWidth="1.2" />
              <rect x="40" y="38" width="13" height="8" rx="2" fill="#0d0e12" stroke="#f0b840" strokeWidth="1.2" />
              <line x1="36" y1="41" x2="40" y2="41" stroke="#f0b840" strokeWidth="2" />
              <polygon points="34,51 42,51 38,56" fill="#291f1d" />
              <path d="M31,60 Q38,65 45,60" fill="none" stroke="#9b7324" strokeWidth="2" strokeLinecap="round" />
            </g>

            {/* Title Typography */}
            <text
              x="92"
              y="58"
              fill="#faf5eb"
              stroke="#120e09"
              strokeWidth="5"
              paintOrder="stroke fill"
              fontFamily="Cinzel, Georgia, serif"
              fontWeight="900"
              fontSize="38"
              letterSpacing="1.5"
            >
              SHERU BHAI
            </text>
            <line x1="94" y1="71" x2="364" y2="71" stroke="#f0b840" strokeWidth="2" />
            <text
              x="94"
              y="98"
              fill="#f5c64c"
              stroke="#120e09"
              strokeWidth="3.5"
              paintOrder="stroke fill"
              fontFamily="Chakra Petch, sans-serif"
              fontWeight="700"
              fontSize="20"
              letterSpacing="3.4"
            >
              THE BILLIONAIRE RUSH
            </text>
          </svg>

          {/* Clean unboxed mode & location metadata */}
          <div className="mt-1 flex flex-wrap items-center gap-2 text-xs sm:text-sm text-[#e6dac6] font-hud">
            <span className="text-[#f7c957] font-bold">{modeInfo.name}</span>
            <span aria-hidden="true">·</span>
            <span>{biomeInfo.name}</span>
            <span aria-hidden="true">·</span>
            <span className="capitalize">{selectedWeather}</span>
          </div>
        </div>

        {/* Primary Play CTA + Compact Secondary Menu Row */}
        <div className="pointer-events-auto flex flex-col gap-2.5 sm:gap-3 w-full max-w-[340px]">
          <button
            type="button"
            data-start="true"
            onClick={(e) => {
              e.currentTarget.blur();
              onStart();
            }}
            className="w-full py-3.5 px-6 rounded-lg bg-[#e8ae32] hover:bg-[#f5bf47] active:translate-y-0.5 text-[#141009] font-hud font-bold text-lg tracking-wider uppercase shadow-lg border-2 border-[#ffdf85] transition-colors cursor-pointer whitespace-nowrap"
          >
            Play Now
          </button>

          <div className="grid grid-cols-3 gap-2">
            <button
              type="button"
              onClick={onOpenGarage}
              className="py-2.5 px-3 rounded-lg bg-[#14100c]/92 hover:bg-[#231b13] border border-[#f0b840]/40 hover:border-[#f0b840] text-[#faf5eb] font-hud font-semibold text-xs sm:text-sm tracking-wide transition-colors cursor-pointer whitespace-nowrap"
            >
              Garage
            </button>
            <button
              type="button"
              onClick={onOpenModes}
              className="py-2.5 px-3 rounded-lg bg-[#14100c]/92 hover:bg-[#231b13] border border-[#f0b840]/40 hover:border-[#f0b840] text-[#faf5eb] font-hud font-semibold text-xs sm:text-sm tracking-wide transition-colors cursor-pointer whitespace-nowrap"
            >
              Modes
            </button>
            <button
              type="button"
              onClick={onOpenMissions}
              className="relative py-2.5 px-3 rounded-lg bg-[#14100c]/92 hover:bg-[#231b13] border border-[#f0b840]/40 hover:border-[#f0b840] text-[#faf5eb] font-hud font-semibold text-xs sm:text-sm tracking-wide transition-colors cursor-pointer whitespace-nowrap"
            >
              Rewards{canClaimDaily ? ' ★' : ''}
            </button>
          </div>
        </div>
      </div>

      {/* Bottom Safe-Margin Borderless Control Hint */}
      <div className="relative z-10 flex items-center justify-between gap-2 text-xs text-[#e5d9c3]/90 font-hud hud-stroke-sm">
        <span className="hidden sm:inline">
          A/D or Arrows Move · W/Space Jump or Drift · S Slide/Brake · Shift Nitro · V/E Enter/Exit Car · C Camera
        </span>
        <span className="sm:hidden">Swipe to Dodge, Jump &amp; Slide · Tap to Drive</span>
        <span className="hidden md:inline text-[#f5c64c]">Enter or Space to Start</span>
      </div>
    </div>
  );
};
