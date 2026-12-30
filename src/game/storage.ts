import { createDefaultSave, sanitizeSaveData } from './rules';
import { SaveData } from './types';

const STORAGE_KEY = 'sheru_bhai_billionaire_rush_save_v1';
const BACKUP_KEY = 'sheru_bhai_billionaire_rush_save_backup_v1';

export function loadSaveData(): SaveData {
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (raw) {
      return sanitizeSaveData(JSON.parse(raw));
    }
    const backup = window.localStorage.getItem(BACKUP_KEY);
    if (backup) {
      return sanitizeSaveData(JSON.parse(backup));
    }
  } catch {
    try {
      const backup = window.localStorage.getItem(BACKUP_KEY);
      if (backup) {
        return sanitizeSaveData(JSON.parse(backup));
      }
    } catch {
      // Fallback to default save
    }
  }
  return createDefaultSave();
}

export function persistSaveData(data: SaveData): void {
  const sanitized = sanitizeSaveData(data);
  const serialized = JSON.stringify(sanitized);
  try {
    const prev = window.localStorage.getItem(STORAGE_KEY);
    if (prev) {
      window.localStorage.setItem(BACKUP_KEY, prev);
    }
    window.localStorage.setItem(STORAGE_KEY, serialized);
  } catch {
    // Ignore storage quota errors gracefully
  }
}

export function resetSaveData(): SaveData {
  const fresh = createDefaultSave();
  try {
    window.localStorage.removeItem(STORAGE_KEY);
    window.localStorage.removeItem(BACKUP_KEY);
  } catch {
    // Ignore
  }
  persistSaveData(fresh);
  return fresh;
}
