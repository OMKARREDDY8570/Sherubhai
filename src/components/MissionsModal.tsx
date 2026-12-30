import React from 'react';
import { DAILY_REWARDS, MISSIONS, SaveData } from '../game/types';
import {
  applyDailyRewardClaim,
  canClaimDailyReward,
  computeMissionProgress,
} from '../game/rules';

interface MissionsModalProps {
  save: SaveData;
  onUpdateSave: (next: SaveData) => void;
  onClose: () => void;
}

export const MissionsModal: React.FC<MissionsModalProps> = ({ save, onUpdateSave, onClose }) => {
  const todayIso = new Date().toISOString().slice(0, 10);
  const dailyAvailable = canClaimDailyReward(save, todayIso);

  const handleClaimDaily = () => {
    const res = applyDailyRewardClaim(save, todayIso);
    if (res.rewardCoins > 0) {
      onUpdateSave(res.nextSave);
    }
  };

  const handleClaimMission = (missionId: string, reward: number) => {
    const progress = computeMissionProgress(save, missionId);
    if (!progress.completed || progress.claimed) return;
    onUpdateSave({
      ...save,
      coins: save.coins + reward,
      totalCoinsEarned: save.totalCoinsEarned + reward,
      claimedMissions: [...save.claimedMissions, missionId],
    });
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Missions and Daily Rewards"
      className="fixed inset-0 z-30 bg-black/70 flex items-center justify-center p-4"
    >
      <div className="w-full max-w-2xl max-h-[90vh] overflow-y-auto rounded-xl bg-[#13100c] border border-[#f0b840]/45 p-5 sm:p-6 flex flex-col gap-5">
        <div className="flex items-center justify-between gap-3">
          <div>
            <h2 className="font-display font-bold text-2xl text-[#faf5eb]">
              Missions &amp; Daily Rewards
            </h2>
            <p className="text-xs text-[#cfc3ae] font-hud">
              Total Earned: <span className="text-[#f7c957] font-bold">{save.totalCoinsEarned.toLocaleString()}</span> · Distance: {save.totalDistance.toLocaleString()}m · Races Won: {save.racesWon}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close Rewards"
            className="px-3 py-1.5 rounded-md bg-[#221b14] hover:bg-[#32271c] border border-[#f0b840]/40 text-xs font-hud font-bold text-[#faf5eb] cursor-pointer"
          >
            Close
          </button>
        </div>

        {/* 7-Day Daily Reward Streak */}
        <div className="p-4 rounded-lg bg-[#19140e] border border-[#f0b840]/30 flex flex-col gap-3">
          <div className="flex items-center justify-between gap-3">
            <div>
              <div className="font-hud font-bold text-sm text-[#f5c64c]">
                7-DAY BILLIONAIRE CHECK-IN
              </div>
              <div className="text-xs text-[#c7bca7]">
                Claim daily coins to unlock hypercars and royal outfits faster.
              </div>
            </div>
            <button
              type="button"
              disabled={!dailyAvailable}
              onClick={handleClaimDaily}
              className={`px-4 py-2 rounded-md font-hud font-bold text-xs uppercase cursor-pointer whitespace-nowrap ${
                dailyAvailable
                  ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009]'
                  : 'bg-white/10 text-[#8a8070] cursor-not-allowed'
              }`}
            >
              {dailyAvailable ? `Claim +${DAILY_REWARDS[save.dailyRewardDay]}` : 'Claimed Today'}
            </button>
          </div>

          <div className="grid grid-cols-7 gap-1.5">
            {DAILY_REWARDS.map((amt, idx) => {
              const isCurrent = idx === save.dailyRewardDay;
              const isPast = idx < save.dailyRewardDay;
              return (
                <div
                  key={idx}
                  className={`p-2 rounded border text-center font-hud ${
                    isCurrent
                      ? 'bg-[#2a2012] border-[#f0b840] text-[#faf5eb]'
                      : isPast
                        ? 'bg-[#16221a] border-[#2b6b45]/60 text-[#8fd1a6]'
                        : 'bg-[#14100c] border-white/10 text-[#9c917e]'
                  }`}
                >
                  <div className="text-[10px]">D{idx + 1}</div>
                  <div className="text-xs font-bold">{amt}</div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Career Missions & Achievements */}
        <div className="flex flex-col gap-2.5">
          <div className="text-xs font-hud font-bold text-[#f5c64c]">CAREER MISSIONS</div>
          {MISSIONS.map((m) => {
            const p = computeMissionProgress(save, m.id);
            const pct = Math.min(100, Math.round((p.current / p.target) * 100));
            return (
              <div
                key={m.id}
                className="p-3.5 rounded-lg bg-[#18140f] border border-white/10 flex items-center justify-between gap-4"
              >
                <div className="flex-1 min-w-0">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="font-hud font-bold text-sm text-[#faf5eb]">{m.title}</span>
                    <span className="font-hud text-xs text-[#f5c64c]">
                      {p.current.toLocaleString()} / {p.target.toLocaleString()}
                    </span>
                  </div>
                  <p className="text-xs text-[#c7bca7] mt-0.5">{m.description}</p>
                  <div className="mt-2 h-1.5 bg-white/10 rounded-xs overflow-hidden">
                    <div
                      className="h-full bg-[#e8ae32]"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                </div>

                <button
                  type="button"
                  disabled={!p.completed || p.claimed}
                  onClick={() => handleClaimMission(m.id, m.reward)}
                  className={`px-3 py-2 rounded font-hud font-bold text-xs whitespace-nowrap ${
                    p.claimed
                      ? 'bg-[#1a3324] text-[#8fd1a6]'
                      : p.completed
                        ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009] cursor-pointer'
                        : 'bg-white/10 text-[#918776] cursor-not-allowed'
                  }`}
                >
                  {p.claimed ? 'Claimed' : `+${m.reward}`}
                </button>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};
