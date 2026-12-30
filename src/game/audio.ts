import { GameSettings } from './types';

export class ProceduralAudioEngine {
  private ctx: AudioContext | null = null;
  private masterGain: GainNode | null = null;
  private sfxGain: GainNode | null = null;
  private musicGain: GainNode | null = null;
  private voiceGain: GainNode | null = null;

  private engineOsc: OscillatorNode | null = null;
  private engineSubOsc: OscillatorNode | null = null;
  private engineFilter: BiquadFilterNode | null = null;
  private engineGain: GainNode | null = null;

  private driftNoise: AudioBufferSourceNode | null = null;
  private driftFilter: BiquadFilterNode | null = null;
  private driftGain: GainNode | null = null;

  private musicTimer: number | null = null;
  private musicStep = 0;
  private settings: GameSettings;
  private isPlaying = false;
  private isDriving = false;

  constructor(settings: GameSettings) {
    this.settings = { ...settings };
  }

  public unlock(fromUserGesture = false) {
    if (!fromUserGesture) {
      const ua = (navigator as Navigator & { userActivation?: { hasBeenActive?: boolean } }).userActivation;
      if (ua && !ua.hasBeenActive) {
        return;
      }
    }
    if (this.ctx) {
      if (this.ctx.state === 'suspended') {
        void this.ctx.resume();
      }
      return;
    }
    try {
      const AudioCtx = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!AudioCtx) return;
      this.ctx = new AudioCtx();
      this.masterGain = this.ctx.createGain();
      this.sfxGain = this.ctx.createGain();
      this.musicGain = this.ctx.createGain();
      this.voiceGain = this.ctx.createGain();

      this.sfxGain.connect(this.masterGain);
      this.musicGain.connect(this.masterGain);
      this.voiceGain.connect(this.masterGain);
      this.masterGain.connect(this.ctx.destination);

      // Continuous RPM Engine Synth (kept silent when running on foot or paused)
      this.engineGain = this.ctx.createGain();
      this.engineGain.gain.value = 0;
      this.engineFilter = this.ctx.createBiquadFilter();
      this.engineFilter.type = 'lowpass';
      this.engineFilter.frequency.value = 280;

      this.engineOsc = this.ctx.createOscillator();
      this.engineOsc.type = 'sawtooth';
      this.engineOsc.frequency.value = 65;

      this.engineSubOsc = this.ctx.createOscillator();
      this.engineSubOsc.type = 'triangle';
      this.engineSubOsc.frequency.value = 32.5;

      this.engineOsc.connect(this.engineFilter);
      this.engineSubOsc.connect(this.engineFilter);
      this.engineFilter.connect(this.engineGain);
      this.engineGain.connect(this.sfxGain);
      this.engineOsc.start();
      this.engineSubOsc.start();

      // Tire Screech / Drift Filtered Noise Loop
      const bufSize = this.ctx.sampleRate * 1.5;
      const noiseBuf = this.ctx.createBuffer(1, bufSize, this.ctx.sampleRate);
      const data = noiseBuf.getChannelData(0);
      for (let i = 0; i < bufSize; i++) {
        data[i] = Math.random() * 2 - 1;
      }
      this.driftNoise = this.ctx.createBufferSource();
      this.driftNoise.buffer = noiseBuf;
      this.driftNoise.loop = true;

      this.driftFilter = this.ctx.createBiquadFilter();
      this.driftFilter.type = 'bandpass';
      this.driftFilter.frequency.value = 1450;
      this.driftFilter.Q.value = 6;

      this.driftGain = this.ctx.createGain();
      this.driftGain.gain.value = 0;

      this.driftNoise.connect(this.driftFilter);
      this.driftFilter.connect(this.driftGain);
      this.driftGain.connect(this.sfxGain);
      this.driftNoise.start();

      this.applySettings(this.settings);
      this.startMusicLoop();
    } catch {
      // Headless or restricted audio contexts fail silently
    }
  }

  public applySettings(settings: GameSettings) {
    this.settings = { ...settings };
    if (!this.ctx || !this.masterGain || !this.sfxGain || !this.musicGain || !this.voiceGain) return;
    const now = this.ctx.currentTime;
    this.masterGain.gain.setTargetAtTime(settings.muted ? 0 : 1, now, 0.04);
    this.sfxGain.gain.setTargetAtTime(settings.sfxVolume, now, 0.04);
    this.musicGain.gain.setTargetAtTime(settings.musicVolume * 0.28, now, 0.04);
    this.voiceGain.gain.setTargetAtTime(settings.voiceVolume, now, 0.04);
  }

  public setPlayState(playing: boolean, driving: boolean) {
    this.isPlaying = playing;
    this.isDriving = driving;
    if (!this.ctx || !this.engineGain || !this.driftGain) return;
    const now = this.ctx.currentTime;
    if (!playing || !driving) {
      this.engineGain.gain.setTargetAtTime(0, now, 0.08);
      this.driftGain.gain.setTargetAtTime(0, now, 0.08);
    }
  }

  public updateDrivingAudio(rpmRatio: number, isDrifting: boolean, isNitro: boolean) {
    if (!this.ctx || !this.engineOsc || !this.engineSubOsc || !this.engineFilter || !this.engineGain || !this.driftGain) {
      return;
    }
    const now = this.ctx.currentTime;
    if (!this.isPlaying || !this.isDriving) {
      this.engineGain.gain.setTargetAtTime(0, now, 0.06);
      this.driftGain.gain.setTargetAtTime(0, now, 0.06);
      return;
    }

    const baseFreq = 58 + rpmRatio * 135 + (isNitro ? 42 : 0);
    this.engineOsc.frequency.setTargetAtTime(baseFreq, now, 0.05);
    this.engineSubOsc.frequency.setTargetAtTime(baseFreq * 0.5, now, 0.05);
    this.engineFilter.frequency.setTargetAtTime(240 + rpmRatio * 750 + (isNitro ? 500 : 0), now, 0.05);
    this.engineGain.gain.setTargetAtTime(isNitro ? 0.16 : 0.11, now, 0.06);
    this.driftGain.gain.setTargetAtTime(isDrifting ? 0.1 : 0, now, 0.06);
  }

  private startMusicLoop() {
    if (this.musicTimer !== null) return;
    // Energetic Indian-fusion minor pentatonic bass groove (118 BPM 8th notes)
    const bassNotes = [110, 110, 130.8, 146.8, 110, 164.8, 146.8, 130.8];
    const leadNotes = [440, 0, 523.25, 587.3, 659.25, 0, 587.3, 523.25];
    this.musicTimer = window.setInterval(() => {
      if (!this.ctx || !this.musicGain || this.settings.muted || this.settings.musicVolume <= 0.01) {
        return;
      }
      if (!this.isPlaying) return;
      const now = this.ctx.currentTime;
      const idx = this.musicStep % bassNotes.length;
      this.musicStep++;

      // Punchy Dhol-inspired kick on beat 0 & 4
      if (idx === 0 || idx === 4 || idx === 6) {
        const kick = this.ctx.createOscillator();
        const kGain = this.ctx.createGain();
        kick.type = 'sine';
        kick.frequency.setValueAtTime(145, now);
        kick.frequency.exponentialRampToValueAtTime(42, now + 0.14);
        kGain.gain.setValueAtTime(0.32, now);
        kGain.gain.exponentialRampToValueAtTime(0.001, now + 0.16);
        kick.connect(kGain);
        kGain.connect(this.musicGain);
        kick.start(now);
        kick.stop(now + 0.18);
      }

      // Synth bassline
      const bass = this.ctx.createOscillator();
      const bGain = this.ctx.createGain();
      bass.type = 'triangle';
      bass.frequency.setValueAtTime(bassNotes[idx], now);
      bGain.gain.setValueAtTime(0.18, now);
      bGain.gain.exponentialRampToValueAtTime(0.001, now + 0.22);
      bass.connect(bGain);
      bGain.connect(this.musicGain);
      bass.start(now);
      bass.stop(now + 0.23);

      // Subtle sitar-like pluck accent
      const leadFreq = leadNotes[idx];
      if (leadFreq > 0 && this.musicStep % 2 === 0) {
        const pluck = this.ctx.createOscillator();
        const pGain = this.ctx.createGain();
        pluck.type = 'sawtooth';
        pluck.frequency.setValueAtTime(leadFreq, now);
        pGain.gain.setValueAtTime(0.055, now);
        pGain.gain.exponentialRampToValueAtTime(0.001, now + 0.18);
        pluck.connect(pGain);
        pGain.connect(this.musicGain);
        pluck.start(now);
        pluck.stop(now + 0.2);
      }
    }, 255);
  }

  public playCoin(combo: number) {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    const pitch = 780 + Math.min(combo, 12) * 45 + (Math.random() - 0.5) * 30;
    osc.type = 'sine';
    osc.frequency.setValueAtTime(pitch, now);
    osc.frequency.exponentialRampToValueAtTime(pitch * 1.48, now + 0.09);
    g.gain.setValueAtTime(0.16, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.14);
    osc.connect(g);
    g.connect(this.sfxGain);
    osc.start(now);
    osc.stop(now + 0.15);
  }

  public playJump() {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(220, now);
    osc.frequency.exponentialRampToValueAtTime(520, now + 0.14);
    g.gain.setValueAtTime(0.18, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.16);
    osc.connect(g);
    g.connect(this.sfxGain);
    osc.start(now);
    osc.stop(now + 0.17);
  }

  public playSlide() {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(240, now);
    osc.frequency.exponentialRampToValueAtTime(85, now + 0.18);
    g.gain.setValueAtTime(0.1, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.2);
    osc.connect(g);
    g.connect(this.sfxGain);
    osc.start(now);
    osc.stop(now + 0.21);
  }

  public playPowerUp() {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    [523.25, 659.25, 783.99, 1046.5].forEach((freq, i) => {
      if (!this.ctx || !this.sfxGain) return;
      const osc = this.ctx.createOscillator();
      const g = this.ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(freq, now + i * 0.055);
      g.gain.setValueAtTime(0.18, now + i * 0.055);
      g.gain.exponentialRampToValueAtTime(0.001, now + i * 0.055 + 0.18);
      osc.connect(g);
      g.connect(this.sfxGain);
      osc.start(now + i * 0.055);
      osc.stop(now + i * 0.055 + 0.2);
    });
  }

  public playEnterVehicle() {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(75, now);
    osc.frequency.exponentialRampToValueAtTime(240, now + 0.26);
    osc.frequency.exponentialRampToValueAtTime(115, now + 0.42);
    g.gain.setValueAtTime(0.24, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.46);
    osc.connect(g);
    g.connect(this.sfxGain);
    osc.start(now);
    osc.stop(now + 0.48);
  }

  public playCrash() {
    if (!this.ctx || !this.sfxGain) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(160, now);
    osc.frequency.exponentialRampToValueAtTime(32, now + 0.34);
    g.gain.setValueAtTime(0.32, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.36);
    osc.connect(g);
    g.connect(this.sfxGain);
    osc.start(now);
    osc.stop(now + 0.38);
  }

  public playLionCue(kind: 'roar' | 'victory') {
    if (!this.ctx || !this.voiceGain) return;
    const now = this.ctx.currentTime;
    if (kind === 'roar') {
      const osc = this.ctx.createOscillator();
      const g = this.ctx.createGain();
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(175, now);
      osc.frequency.linearRampToValueAtTime(112, now + 0.35);
      g.gain.setValueAtTime(0.16, now);
      g.gain.exponentialRampToValueAtTime(0.001, now + 0.38);
      osc.connect(g);
      g.connect(this.voiceGain);
      osc.start(now);
      osc.stop(now + 0.4);
    } else {
      [523.25, 659.25, 783.99, 1046.5, 1318.5].forEach((f, idx) => {
        if (!this.ctx || !this.voiceGain) return;
        const osc = this.ctx.createOscillator();
        const g = this.ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(f, now + idx * 0.08);
        g.gain.setValueAtTime(0.18, now + idx * 0.08);
        g.gain.exponentialRampToValueAtTime(0.001, now + idx * 0.08 + 0.25);
        osc.connect(g);
        g.connect(this.voiceGain);
        osc.start(now + idx * 0.08);
        osc.stop(now + idx * 0.08 + 0.27);
      });
    }
  }

  public dispose() {
    if (this.musicTimer !== null) {
      clearInterval(this.musicTimer);
      this.musicTimer = null;
    }
    try {
      this.engineOsc?.stop();
      this.engineSubOsc?.stop();
      this.driftNoise?.stop();
      void this.ctx?.close();
    } catch {
      // Ignore cleanup errors
    }
    this.ctx = null;
  }
}
