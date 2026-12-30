import React from 'react';
import { RunOutcome } from '../game/types';

interface PauseModalProps {
  onResume: () => void;
  onRestart: () => void;
  onOpenSettings: () => void;
  onReturnTitle: () => void;
}

export const PauseModal: React.FC<PauseModalProps> = ({
  onResume,
  onRestart,
  onOpenSettings,
  onReturnTitle,
}) => {
  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Game Paused"
      className="fixed inset-0 z-20 bg-black/68 flex items-center justify-center p-4"
    >
      <div className="w-full max-w-sm rounded-xl bg-[#13100c] border border-[#f0b840]/50 p-6 flex flex-col gap-5 text-center">
        <div>
          <h2 className="font-display font-bold text-3xl text-[#faf5eb]">Paused</h2>
          <p className="text-xs text-[#cfc3ae] font-hud mt-1">
            Press Esc or P anytime to resume the rush.
          </p>
        </div>

        <div className="flex flex-col gap-2.5">
          <button
            type="button"
            onClick={onResume}
            className="w-full py-3 rounded-lg bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009] font-hud font-bold text-sm uppercase tracking-wider cursor-pointer"
          >
            Resume
          </button>
          <button
            type="button"
            onClick={onRestart}
            className="w-full py-2.5 rounded-lg bg-[#201912] hover:bg-[#2e2318] border border-[#f0b840]/40 text-[#faf5eb] font-hud font-bold text-sm uppercase tracking-wider cursor-pointer"
          >
            Restart Run
          </button>
          <button
            type="button"
            onClick={onOpenSettings}
            className="w-full py-2.5 rounded-lg bg-[#201912] hover:bg-[#2e2318] border border-white/15 text-[#e6dac6] font-hud font-bold text-sm uppercase tracking-wider cursor-pointer"
          >
            Settings
          </button>
          <button
            type="button"
            onClick={onReturnTitle}
            className="w-full py-2.5 rounded-lg bg-transparent hover:bg-white/10 text-[#c7bca7] font-hud font-semibold text-sm uppercase tracking-wider cursor-pointer"
          >
            Main Menu
          </button>
        </div>
      </div>
    </div>
  );
};

interface GameOverModalProps {
  outcome: RunOutcome;
  onPlayAgain: () => void;
  onOpenGarage: () => void;
  onReturnTitle: () => void;
}

export const GameOverModal: React.FC<GameOverModalProps> = ({
  outcome,
  onPlayAgain,
  onOpenGarage,
  onReturnTitle,
}) => {
  const totalEarned = outcome.coinsCollected + outcome.bonusCoins;

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label={outcome.victory ? 'Victory Results' : 'Run Finished'}
      className="fixed inset-0 z-20 bg-black/72 flex items-center justify-center p-4"
    >
      <div className="w-full max-w-md rounded-xl bg-[#13100c] border border-[#f0b840]/55 p-6 flex flex-col gap-5 text-center">
        <div>
          <h2
            className={`font-display font-black text-3xl ${
              outcome.victory ? 'text-[#f7c957]' : 'text-[#faf5eb]'
            }`}
          >
            {outcome.victory ? 'Royal Victory' : 'Run Complete'}
          </h2>
          <p className="text-sm text-[#d6cbb8] mt-1">{outcome.reason}</p>
        </div>

        {/* 3 Tabular Stat Tiles */}
        <div className="grid grid-cols-3 gap-2.5">
          <div className="p-3 rounded-lg bg-[#1c1610] border border-white/10">
            <div className="text-[10px] font-hud text-[#c7bca7]">SCORE</div>
            <div className="font-hud font-bold text-lg text-[#faf5eb]">
              {outcome.score.toLocaleString()}
            </div>
            <div className="text-[10px] font-hud text-[#f5c64c]">
              {outcome.isNewBest ? 'NEW BEST' : `BEST ${outcome.bestScore.toLocaleString()}`}
            </div>
          </div>

          <div className="p-3 rounded-lg bg-[#1c1610] border border-white/10">
            <div className="text-[10px] font-hud text-[#c7bca7]">DISTANCE</div>
            <div className="font-hud font-bold text-lg text-[#faf5eb]">
              {outcome.distance.toLocaleString()}m
            </div>
            <div className="text-[10px] font-hud text-[#c7bca7]">
              {outcome.mode === 'street_race' ? `POS #${outcome.racePosition}` : `${outcome.nearMisses} NEAR-MISS`}
            </div>
          </div>

          <div className="p-3 rounded-lg bg-[#1c1610] border border-white/10">
            <div className="text-[10px] font-hud text-[#c7bca7]">COINS</div>
            <div className="font-hud font-bold text-lg text-[#f7c957]">
              +{totalEarned}
            </div>
            <div className="text-[10px] font-hud text-[#c7bca7]">
              {outcome.driftScore > 0 ? `DRIFT ${outcome.driftScore}` : `+${outcome.bonusCoins} BONUS`}
            </div>
          </div>
        </div>

        <div className="flex flex-col gap-2.5">
          <button
            type="button"
            data-start="true"
            onClick={(e) => {
              e.currentTarget.blur();
              onPlayAgain();
            }}
            className="w-full py-3 rounded-lg bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009] font-hud font-bold text-base uppercase tracking-wider cursor-pointer"
          >
            {outcome.victory ? 'Race Again' : 'Try Again'}
          </button>
          <div className="grid grid-cols-2 gap-2">
            <button
              type="button"
              onClick={onOpenGarage}
              className="py-2.5 rounded-lg bg-[#201912] hover:bg-[#2e2318] border border-[#f0b840]/40 text-[#faf5eb] font-hud font-bold text-xs uppercase tracking-wider cursor-pointer"
            >
              Garage
            </button>
            <button
              type="button"
              onClick={onReturnTitle}
              className="py-2.5 rounded-lg bg-[#201912] hover:bg-[#2e2318] border border-white/15 text-[#d6cbb8] font-hud font-bold text-xs uppercase tracking-wider cursor-pointer"
            >
              Main Menu
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};
