import React, { useCallback, useEffect, useRef, useState } from 'react';
import { SheruGameEngine } from './game/engine';
import { canClaimDailyReward } from './game/rules';
import { loadSaveData, persistSaveData, resetSaveData } from './game/storage';
import {
  BiomeId,
  GameModeId,
  GameSettings,
  HudSnapshot,
  RunOutcome,
  SaveData,
  WeatherId,
} from './game/types';
import { TitleOverlay } from './components/TitleOverlay';
import { GameHud } from './components/GameHud';
import { GarageModal } from './components/GarageModal';
import { ModesModal } from './components/ModesModal';
import { MissionsModal } from './components/MissionsModal';
import { SettingsModal } from './components/SettingsModal';
import { GameOverModal, PauseModal } from './components/StatusModals';

type ActiveModal = 'none' | 'garage' | 'modes' | 'missions' | 'settings';

const INITIAL_HUD: HudSnapshot = {
  screen: 'title',
  mode: 'endless_rush',
  phase: 'running',
  biome: 'mumbai_marine',
  weather: 'sunset',
  cameraMode: 'chase',
  score: 0,
  coinsRun: 0,
  distance: 0,
  speedKmh: 0,
  rpmRatio: 0,
  gear: 1,
  engineTemp: 86,
  nitro: 70,
  fuel: 100,
  vehicleCharge: 55,
  health: 3,
  maxHealth: 3,
  multiplier: 1,
  comboCount: 0,
  driftScore: 0,
  currentDrift: 0,
  nearMisses: 0,
  racePosition: 1,
  raceProgress: 0,
  challengeTimer: 60,
  activePowerUps: [],
  dialogueLine: null,
  minimapBlips: [],
  isDrifting: false,
  isNitroActive: false,
  hasShield: false,
  surface: 'asphalt',
  victory: false,
  endReason: '',
};

export function App() {
  const canvasMountRef = useRef<HTMLDivElement | null>(null);
  const engineRef = useRef<SheruGameEngine | null>(null);

  const [save, setSave] = useState<SaveData>(() => loadSaveData());
  const saveRef = useRef<SaveData>(save);
  saveRef.current = save;

  const [hud, setHud] = useState<HudSnapshot>(INITIAL_HUD);
  const [selectedMode, setSelectedMode] = useState<GameModeId>('endless_rush');
  const [selectedBiome, setSelectedBiome] = useState<BiomeId>('mumbai_marine');
  const [selectedWeather, setSelectedWeather] = useState<WeatherId>('sunset');
  const [activeModal, setActiveModal] = useState<ActiveModal>('none');
  const [lastOutcome, setLastOutcome] = useState<RunOutcome | null>(null);
  const [isTouchViewport, setIsTouchViewport] = useState(false);

  const updateSave = useCallback((next: SaveData) => {
    setSave(next);
    saveRef.current = next;
    persistSaveData(next);
    engineRef.current?.updateSave(next);
  }, []);

  const handleRunFinished = useCallback((outcome: RunOutcome) => {
    setLastOutcome(outcome);
    const cur = saveRef.current;
    const earned = outcome.coinsCollected + outcome.bonusCoins;
    const entered = engineRef.current?.getVehiclesEnteredThisRun() ?? 0;
    const next: SaveData = {
      ...cur,
      coins: cur.coins + earned,
      totalCoinsEarned: cur.totalCoinsEarned + earned,
      bestScore: Math.max(cur.bestScore, outcome.score),
      bestDistance: Math.max(cur.bestDistance, outcome.distance),
      bestDriftScore: Math.max(cur.bestDriftScore, outcome.driftScore),
      totalDistance: cur.totalDistance + outcome.distance,
      totalNearMisses: cur.totalNearMisses + outcome.nearMisses,
      totalVehiclesEntered: cur.totalVehiclesEntered + entered,
      racesWon: cur.racesWon + (outcome.mode === 'street_race' && outcome.victory ? 1 : 0),
    };
    setSave(next);
    saveRef.current = next;
    persistSaveData(next);
    engineRef.current?.updateSave(next);
  }, []);

  // Mount Three.js WebGL engine ONCE in isolated ref container
  useEffect(() => {
    const mountEl = canvasMountRef.current;
    if (!mountEl) return;

    const engine = new SheruGameEngine(mountEl, saveRef.current, {
      onHudUpdate: (snap) => setHud(snap),
      onRunFinished: handleRunFinished,
    });
    engineRef.current = engine;

    const params = new URLSearchParams(window.location.search);
    if (params.get('autostart') === '1') {
      const paramMode = params.get('mode') as GameModeId | null;
      const validModes: GameModeId[] = [
        'endless_rush',
        'street_race',
        'traffic_challenge',
        'drift_challenge',
        'free_roam',
      ];
      const startMode = paramMode && validModes.includes(paramMode) ? paramMode : 'endless_rush';
      setSelectedMode(startMode);
      engine.startRun(startMode, 'mumbai_marine', 'sunset');
    }

    const checkTouch = () => {
      setIsTouchViewport(window.innerWidth <= 820 || 'ontouchstart' in window);
    };
    checkTouch();
    window.addEventListener('resize', checkTouch);

    return () => {
      window.removeEventListener('resize', checkTouch);
      engine.dispose();
      engineRef.current = null;
    };
  }, [handleRunFinished]);

  // Sync game state machine to document.body.dataset.state
  useEffect(() => {
    document.body.dataset.state = hud.screen;
  }, [hud.screen]);

  // Update 3D showcase framing when Garage opens/closes
  useEffect(() => {
    engineRef.current?.setShowcaseFocus(activeModal === 'garage' ? 'garage' : 'title');
  }, [activeModal]);

  const handleStartGame = useCallback(
    (modeOverride?: GameModeId) => {
      setActiveModal('none');
      setLastOutcome(null);
      const m = modeOverride ?? selectedMode;
      document.body.dataset.state = 'playing';
      engineRef.current?.startRun(m, selectedBiome, selectedWeather);
    },
    [selectedMode, selectedBiome, selectedWeather],
  );

  // Title Enter/Space Start Handshake + Global Mute [M] + Restart [R]
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.code === 'KeyM') {
        const cur = saveRef.current;
        updateSave({
          ...cur,
          settings: { ...cur.settings, muted: !cur.settings.muted },
        });
        return;
      }
      if (e.code === 'KeyR' && hud.screen === 'playing') {
        handleStartGame();
        return;
      }
      if (hud.screen === 'title' && activeModal === 'none') {
        if (e.code === 'Enter' || e.code === 'Space') {
          e.preventDefault();
          handleStartGame();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [hud.screen, activeModal, handleStartGame, updateSave]);

  const handleToggleMute = useCallback(() => {
    const cur = saveRef.current;
    updateSave({
      ...cur,
      settings: { ...cur.settings, muted: !cur.settings.muted },
    });
  }, [updateSave]);

  const handleUpdateSettings = useCallback(
    (nextSettings: GameSettings) => {
      updateSave({ ...saveRef.current, settings: nextSettings });
    },
    [updateSave],
  );

  const handleResetSave = useCallback(() => {
    const fresh = resetSaveData();
    setSave(fresh);
    saveRef.current = fresh;
    engineRef.current?.updateSave(fresh);
  }, []);

  const handleSelectBiome = useCallback(
    (biome: BiomeId) => {
      setSelectedBiome(biome);
      engineRef.current?.setBiomeAndWeather(biome, selectedWeather, false);
    },
    [selectedWeather],
  );

  const handleSelectWeather = useCallback(
    (weather: WeatherId) => {
      setSelectedWeather(weather);
      engineRef.current?.setBiomeAndWeather(selectedBiome, weather, false);
    },
    [selectedBiome],
  );

  const todayIso = new Date().toISOString().slice(0, 10);
  const canClaimDaily = canClaimDailyReward(save, todayIso);
  const showTouchButtons = save.settings.showTouchControls || isTouchViewport;

  return (
    <main className="relative w-full h-full overflow-hidden bg-[#0b0907]">
      {/* Isolated WebGL Mount Container */}
      <div
        ref={canvasMountRef}
        data-testid="game-canvas-container"
        className="fixed inset-0 w-full h-full"
      />

      {/* TITLE SCREEN OVERLAY */}
      {hud.screen === 'title' && activeModal === 'none' && (
        <TitleOverlay
          save={save}
          selectedMode={selectedMode}
          selectedBiome={selectedBiome}
          selectedWeather={selectedWeather}
          canClaimDaily={canClaimDaily}
          onStart={() => handleStartGame()}
          onOpenGarage={() => setActiveModal('garage')}
          onOpenModes={() => setActiveModal('modes')}
          onOpenMissions={() => setActiveModal('missions')}
          onOpenSettings={() => setActiveModal('settings')}
          onToggleMute={handleToggleMute}
        />
      )}

      {/* LIVE PLAYING HUD */}
      {hud.screen === 'playing' && (
        <GameHud
          hud={hud}
          muted={save.settings.muted}
          showTouchControls={showTouchButtons}
          onPause={() => engineRef.current?.pauseGame()}
          onRestart={() => handleStartGame()}
          onToggleMute={handleToggleMute}
          onCycleCamera={() => engineRef.current?.cycleCameraMode()}
          onToggleHybrid={() => engineRef.current?.toggleVehicleHybrid()}
          onRunnerAction={(a) => engineRef.current?.triggerRunnerAction(a)}
          onTouchDrive={(c, active) => engineRef.current?.setTouchControl(c, active)}
        />
      )}

      {/* PAUSE MODAL */}
      {hud.screen === 'paused' && activeModal === 'none' && (
        <PauseModal
          onResume={() => engineRef.current?.resumeGame()}
          onRestart={() => handleStartGame()}
          onOpenSettings={() => setActiveModal('settings')}
          onReturnTitle={() => {
            setActiveModal('none');
            engineRef.current?.returnToTitle();
          }}
        />
      )}

      {/* GAME OVER / VICTORY MODAL */}
      {hud.screen === 'gameover' && lastOutcome && activeModal === 'none' && (
        <GameOverModal
          outcome={lastOutcome}
          onPlayAgain={() => handleStartGame()}
          onOpenGarage={() => {
            engineRef.current?.returnToTitle();
            setActiveModal('garage');
          }}
          onReturnTitle={() => {
            setLastOutcome(null);
            engineRef.current?.returnToTitle();
          }}
        />
      )}

      {/* SECONDARY MODALS (GARAGE, MODES, MISSIONS, SETTINGS) */}
      {activeModal === 'garage' && (
        <GarageModal
          save={save}
          onUpdateSave={updateSave}
          onClose={() => setActiveModal('none')}
        />
      )}

      {activeModal === 'modes' && (
        <ModesModal
          selectedMode={selectedMode}
          selectedBiome={selectedBiome}
          selectedWeather={selectedWeather}
          onSelectMode={setSelectedMode}
          onSelectBiome={handleSelectBiome}
          onSelectWeather={handleSelectWeather}
          onPlaySelected={() => handleStartGame(selectedMode)}
          onClose={() => setActiveModal('none')}
        />
      )}

      {activeModal === 'missions' && (
        <MissionsModal
          save={save}
          onUpdateSave={updateSave}
          onClose={() => setActiveModal('none')}
        />
      )}

      {activeModal === 'settings' && (
        <SettingsModal
          save={save}
          onUpdateSettings={handleUpdateSettings}
          onResetSave={handleResetSave}
          onClose={() => setActiveModal('none')}
        />
      )}
    </main>
  );
}

export default App;
