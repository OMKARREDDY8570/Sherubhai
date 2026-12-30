import React, { useState } from 'react';
import { GameSettings, GearboxMode, GraphicsQuality, SaveData } from '../game/types';

interface SettingsModalProps {
  save: SaveData;
  onUpdateSettings: (next: GameSettings) => void;
  onResetSave: () => void;
  onClose: () => void;
}

export const SettingsModal: React.FC<SettingsModalProps> = ({
  save,
  onUpdateSettings,
  onResetSave,
  onClose,
}) => {
  const [confirmReset, setConfirmReset] = useState(false);
  const s = save.settings;

  const patch = (partial: Partial<GameSettings>) => {
    onUpdateSettings({ ...s, ...partial });
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Game Settings"
      className="fixed inset-0 z-30 bg-black/70 flex items-center justify-center p-4"
    >
      <div className="w-full max-w-lg max-h-[90vh] overflow-y-auto rounded-xl bg-[#13100c] border border-[#f0b840]/45 p-5 sm:p-6 flex flex-col gap-5">
        <div className="flex items-center justify-between">
          <h2 className="font-display font-bold text-2xl text-[#faf5eb]">Settings</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close Settings"
            className="px-3 py-1.5 rounded-md bg-[#221b14] hover:bg-[#32271c] border border-[#f0b840]/40 text-xs font-hud font-bold text-[#faf5eb] cursor-pointer"
          >
            Done
          </button>
        </div>

        {/* Graphics Quality Preset */}
        <div>
          <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">GRAPHICS PRESET</div>
          <div className="grid grid-cols-3 gap-2">
            {(['low', 'medium', 'high'] as GraphicsQuality[]).map((q) => (
              <button
                key={q}
                type="button"
                onClick={() => patch({ graphics: q })}
                className={`py-2 px-3 rounded-md border font-hud font-bold text-xs uppercase cursor-pointer ${
                  s.graphics === q
                    ? 'bg-[#e8ae32] text-[#141009] border-[#ffdf85]'
                    : 'bg-[#18140f] text-[#d6cbb8] border-white/15'
                }`}
              >
                {q}
              </button>
            ))}
          </div>
        </div>

        {/* Gearbox Mode & On-Screen Controls */}
        <div className="grid sm:grid-cols-2 gap-4">
          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">GEARBOX</div>
            <div className="grid grid-cols-2 gap-2">
              {(['auto', 'manual'] as GearboxMode[]).map((g) => (
                <button
                  key={g}
                  type="button"
                  onClick={() => patch({ gearbox: g })}
                  className={`py-2 px-2 rounded-md border font-hud font-bold text-xs uppercase cursor-pointer ${
                    s.gearbox === g
                      ? 'bg-[#e8ae32] text-[#141009] border-[#ffdf85]'
                      : 'bg-[#18140f] text-[#d6cbb8] border-white/15'
                  }`}
                >
                  {g}
                </button>
              ))}
            </div>
          </div>

          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">TOUCH BUTTONS</div>
            <button
              type="button"
              onClick={() => patch({ showTouchControls: !s.showTouchControls })}
              className={`w-full py-2 px-3 rounded-md border font-hud font-bold text-xs uppercase cursor-pointer ${
                s.showTouchControls
                  ? 'bg-[#e8ae32] text-[#141009] border-[#ffdf85]'
                  : 'bg-[#18140f] text-[#d6cbb8] border-white/15'
              }`}
            >
              {s.showTouchControls ? 'On-Screen Controls: ON' : 'On-Screen Controls: AUTO'}
            </button>
          </div>
        </div>

        {/* Steering Sensitivity & Audio Mixers */}
        <div className="flex flex-col gap-3.5">
          <label className="flex flex-col gap-1.5 text-xs font-hud text-[#e6dac6]">
            <div className="flex justify-between">
              <span>STEERING SENSITIVITY</span>
              <span className="text-[#f5c64c]">{Math.round(s.steeringSensitivity * 100)}%</span>
            </div>
            <input
              type="range"
              min="0.5"
              max="1.5"
              step="0.05"
              value={s.steeringSensitivity}
              onChange={(e) => patch({ steeringSensitivity: parseFloat(e.target.value) })}
              className="accent-[#e8ae32]"
            />
          </label>

          <label className="flex flex-col gap-1.5 text-xs font-hud text-[#e6dac6]">
            <div className="flex justify-between">
              <span>MUSIC VOLUME</span>
              <span className="text-[#f5c64c]">{Math.round(s.musicVolume * 100)}%</span>
            </div>
            <input
              type="range"
              min="0"
              max="1"
              step="0.05"
              value={s.musicVolume}
              onChange={(e) => patch({ musicVolume: parseFloat(e.target.value) })}
              className="accent-[#e8ae32]"
            />
          </label>

          <label className="flex flex-col gap-1.5 text-xs font-hud text-[#e6dac6]">
            <div className="flex justify-between">
              <span>ENGINE &amp; SFX VOLUME</span>
              <span className="text-[#f5c64c]">{Math.round(s.sfxVolume * 100)}%</span>
            </div>
            <input
              type="range"
              min="0"
              max="1"
              step="0.05"
              value={s.sfxVolume}
              onChange={(e) => patch({ sfxVolume: parseFloat(e.target.value) })}
              className="accent-[#e8ae32]"
            />
          </label>

          <label className="flex flex-col gap-1.5 text-xs font-hud text-[#e6dac6]">
            <div className="flex justify-between">
              <span>VOICE &amp; CUES VOLUME</span>
              <span className="text-[#f5c64c]">{Math.round(s.voiceVolume * 100)}%</span>
            </div>
            <input
              type="range"
              min="0"
              max="1"
              step="0.05"
              value={s.voiceVolume}
              onChange={(e) => patch({ voiceVolume: parseFloat(e.target.value) })}
              className="accent-[#e8ae32]"
            />
          </label>
        </div>

        {/* Save Data Management */}
        <div className="pt-3 border-t border-white/10 flex items-center justify-between gap-3">
          <span className="text-xs text-[#b5a994]">Local Save Data</span>
          {!confirmReset ? (
            <button
              type="button"
              onClick={() => setConfirmReset(true)}
              className="px-3 py-1.5 rounded border border-red-500/45 text-red-300 hover:bg-red-950/50 text-xs font-hud font-bold cursor-pointer"
            >
              Reset Progress
            </button>
          ) : (
            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={() => setConfirmReset(false)}
                className="px-2.5 py-1 rounded bg-white/10 text-xs font-hud text-[#faf5eb] cursor-pointer"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => {
                  onResetSave();
                  setConfirmReset(false);
                }}
                className="px-3 py-1 rounded bg-red-600 hover:bg-red-500 text-xs font-hud font-bold text-white cursor-pointer"
              >
                Confirm Reset
              </button>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
