import React, { useState } from 'react';
import {
  CHAINS,
  ChainId,
  PAINT_SWATCHES,
  SaveData,
  SHADES,
  ShadesId,
  SUITS,
  SuitId,
  VEHICLES,
  VehicleId,
} from '../game/types';
import { getEffectiveVehicleStats, getUpgradeCost, getVehicleSpec } from '../game/rules';

interface GarageModalProps {
  save: SaveData;
  onUpdateSave: (next: SaveData) => void;
  onClose: () => void;
}

export const GarageModal: React.FC<GarageModalProps> = ({ save, onUpdateSave, onClose }) => {
  const [tab, setTab] = useState<'vehicles' | 'upgrades' | 'sheru'>('vehicles');

  const selectedSpec = getVehicleSpec(save.selectedVehicle);
  const currentUpgrades = save.vehicleUpgrades[save.selectedVehicle] ?? {
    engine: 1,
    nitro: 1,
    handling: 1,
  };
  const stats = getEffectiveVehicleStats(selectedSpec, currentUpgrades);

  const selectOrBuyVehicle = (id: VehicleId, price: number) => {
    if (save.unlockedVehicles.includes(id)) {
      onUpdateSave({ ...save, selectedVehicle: id });
      return;
    }
    if (save.coins < price) return;
    onUpdateSave({
      ...save,
      coins: save.coins - price,
      unlockedVehicles: [...save.unlockedVehicles, id],
      selectedVehicle: id,
    });
  };

  const setVehiclePaint = (hex: string) => {
    onUpdateSave({
      ...save,
      vehiclePaints: {
        ...save.vehiclePaints,
        [save.selectedVehicle]: hex,
      },
    });
  };

  const buyUpgrade = (field: 'engine' | 'nitro' | 'handling') => {
    const level = currentUpgrades[field];
    const cost = getUpgradeCost(level);
    if (level >= 5 || save.coins < cost) return;
    onUpdateSave({
      ...save,
      coins: save.coins - cost,
      vehicleUpgrades: {
        ...save.vehicleUpgrades,
        [save.selectedVehicle]: {
          ...currentUpgrades,
          [field]: level + 1,
        },
      },
    });
  };

  const selectOrBuySuit = (id: SuitId, price: number) => {
    if (save.unlockedSuits.includes(id)) {
      onUpdateSave({ ...save, selectedSuit: id });
      return;
    }
    if (save.coins < price) return;
    onUpdateSave({
      ...save,
      coins: save.coins - price,
      unlockedSuits: [...save.unlockedSuits, id],
      selectedSuit: id,
    });
  };

  const selectOrBuyShades = (id: ShadesId, price: number) => {
    if (save.unlockedShades.includes(id)) {
      onUpdateSave({ ...save, selectedShades: id });
      return;
    }
    if (save.coins < price) return;
    onUpdateSave({
      ...save,
      coins: save.coins - price,
      unlockedShades: [...save.unlockedShades, id],
      selectedShades: id,
    });
  };

  const selectOrBuyChain = (id: ChainId, price: number) => {
    if (save.unlockedChains.includes(id)) {
      onUpdateSave({ ...save, selectedChain: id });
      return;
    }
    if (save.coins < price) return;
    onUpdateSave({
      ...save,
      coins: save.coins - price,
      unlockedChains: [...save.unlockedChains, id],
      selectedChain: id,
    });
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Billionaire Garage and Style"
      className="fixed inset-y-0 left-0 z-30 w-full max-w-[440px] bg-[#110e0b]/96 border-r border-[#f0b840]/35 p-5 sm:p-6 flex flex-col gap-4 overflow-y-auto"
    >
      <div className="flex items-center justify-between gap-3">
        <div>
          <h2 className="font-display font-bold text-xl text-[#faf5eb]">Billionaire Garage</h2>
          <p className="text-xs text-[#d6cbb8] font-hud">
            Balance: <span className="text-[#f7c957] font-bold">{save.coins.toLocaleString()} Coins</span>
          </p>
        </div>
        <button
          type="button"
          onClick={onClose}
          aria-label="Close Garage"
          className="px-3 py-1.5 rounded-md bg-[#221b14] hover:bg-[#32271c] border border-[#f0b840]/40 text-xs font-hud font-bold text-[#faf5eb] cursor-pointer"
        >
          Done
        </button>
      </div>

      {/* Category Tabs */}
      <div className="grid grid-cols-3 gap-1 p-1 rounded-lg bg-[#1d1711]">
        {(
          [
            ['vehicles', 'Vehicles'],
            ['upgrades', 'Paint & Tune'],
            ['sheru', 'Sheru Style'],
          ] as const
        ).map(([id, label]) => (
          <button
            key={id}
            type="button"
            onClick={() => setTab(id)}
            className={`py-2 px-2 rounded-md text-xs font-hud font-bold transition-colors cursor-pointer whitespace-nowrap ${
              tab === id
                ? 'bg-[#e8ae32] text-[#141009]'
                : 'text-[#d6cbb8] hover:text-[#faf5eb]'
            }`}
          >
            {label}
          </button>
        ))}
      </div>

      {/* TAB 1: VEHICLES */}
      {tab === 'vehicles' && (
        <div className="flex flex-col gap-3">
          {VEHICLES.map((v) => {
            const owned = save.unlockedVehicles.includes(v.id);
            const active = save.selectedVehicle === v.id;
            const canAfford = save.coins >= v.price;
            return (
              <div
                key={v.id}
                className={`p-3.5 rounded-lg border transition-colors ${
                  active
                    ? 'bg-[#211a12] border-[#f0b840]'
                    : 'bg-[#17130e] border-white/10'
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <div className="font-hud font-bold text-sm text-[#faf5eb]">{v.name}</div>
                    <div className="text-xs text-[#c7bca7]">
                      {v.category} · {v.topSpeedKmh} km/h
                    </div>
                  </div>
                  <button
                    type="button"
                    disabled={!owned && !canAfford}
                    onClick={() => selectOrBuyVehicle(v.id, v.price)}
                    className={`px-3 py-1.5 rounded text-xs font-hud font-bold cursor-pointer whitespace-nowrap ${
                      active
                        ? 'bg-[#2b6b45] text-[#faf5eb]'
                        : owned
                          ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009]'
                          : canAfford
                            ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009]'
                            : 'bg-white/10 text-[#8a8070] cursor-not-allowed'
                    }`}
                  >
                    {active ? 'Equipped' : owned ? 'Select' : `Buy ${v.price}`}
                  </button>
                </div>
                <div className="mt-2.5 grid grid-cols-3 gap-2 text-[11px] font-hud text-[#d6cbb8]">
                  <div>ACC {v.acceleration}</div>
                  <div>HDL {v.handling}</div>
                  <div>DRF {v.driftControl}</div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* TAB 2: PAINT & PERFORMANCE UPGRADES */}
      {tab === 'upgrades' && (
        <div className="flex flex-col gap-5">
          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">
              CLEARCOAT PAINT · {selectedSpec.name}
            </div>
            <div className="grid grid-cols-3 gap-2">
              {PAINT_SWATCHES.map((sw) => {
                const isSelected = save.vehiclePaints[save.selectedVehicle] === sw.hex;
                return (
                  <button
                    key={sw.id}
                    type="button"
                    onClick={() => setVehiclePaint(sw.hex)}
                    className={`p-2 rounded-md border text-left flex items-center gap-2 cursor-pointer ${
                      isSelected ? 'border-[#f0b840] bg-[#241c13]' : 'border-white/12 bg-[#17130e]'
                    }`}
                  >
                    <span
                      className="w-4 h-4 rounded-xs border border-white/30 shrink-0"
                      style={{ backgroundColor: sw.hex }}
                    />
                    <span className="text-[11px] font-hud text-[#faf5eb] truncate">{sw.name}</span>
                  </button>
                );
              })}
            </div>
          </div>

          <div className="flex flex-col gap-3">
            <div className="text-xs font-hud font-bold text-[#f5c64c]">
              ENGINE & PERFORMANCE UPGRADES
            </div>
            {(
              [
                ['engine', 'Twin-Turbo Engine', `Top Speed ${stats.topSpeedKmh} km/h`],
                ['handling', 'Suspension & Tires', `Grip Rating ${stats.handling}`],
                ['nitro', 'Royal Nitro Tank', `Capacity ${stats.nitroCapacity}`],
              ] as const
            ).map(([field, label, statText]) => {
              const lvl = currentUpgrades[field];
              const cost = getUpgradeCost(lvl);
              const maxed = lvl >= 5;
              return (
                <div
                  key={field}
                  className="p-3 rounded-lg bg-[#17130e] border border-white/10 flex items-center justify-between gap-3"
                >
                  <div>
                    <div className="font-hud font-bold text-sm text-[#faf5eb]">{label}</div>
                    <div className="text-xs text-[#c7bca7]">
                      Lv {lvl}/5 · {statText}
                    </div>
                  </div>
                  <button
                    type="button"
                    disabled={maxed || save.coins < cost}
                    onClick={() => buyUpgrade(field)}
                    className={`px-3 py-1.5 rounded text-xs font-hud font-bold whitespace-nowrap ${
                      maxed
                        ? 'bg-[#2b6b45] text-[#faf5eb]'
                        : save.coins >= cost
                          ? 'bg-[#e8ae32] hover:bg-[#f5bf47] text-[#141009] cursor-pointer'
                          : 'bg-white/10 text-[#8a8070] cursor-not-allowed'
                    }`}
                  >
                    {maxed ? 'Maxed' : `Upgrade ${cost}`}
                  </button>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* TAB 3: SHERU BHAI OUTFIT, SHADES & GOLD CHAINS */}
      {tab === 'sheru' && (
        <div className="flex flex-col gap-4">
          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">LUXURY SUITS</div>
            <div className="flex flex-col gap-2">
              {SUITS.map((item) => {
                const owned = save.unlockedSuits.includes(item.id);
                const active = save.selectedSuit === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    disabled={!owned && save.coins < item.price}
                    onClick={() => selectOrBuySuit(item.id, item.price)}
                    className={`p-2.5 rounded-lg border flex items-center justify-between cursor-pointer ${
                      active ? 'bg-[#241c13] border-[#f0b840]' : 'bg-[#17130e] border-white/10'
                    }`}
                  >
                    <div className="flex items-center gap-2.5">
                      <span
                        className="w-5 h-5 rounded-xs border border-white/30"
                        style={{ backgroundColor: item.primaryColor }}
                      />
                      <span className="font-hud text-sm text-[#faf5eb]">{item.name}</span>
                    </div>
                    <span className="font-hud text-xs font-bold text-[#f5c64c]">
                      {active ? 'Equipped' : owned ? 'Wear' : `${item.price} Coins`}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">SUNGLASSES</div>
            <div className="flex flex-col gap-2">
              {SHADES.map((item) => {
                const owned = save.unlockedShades.includes(item.id);
                const active = save.selectedShades === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    disabled={!owned && save.coins < item.price}
                    onClick={() => selectOrBuyShades(item.id, item.price)}
                    className={`p-2.5 rounded-lg border flex items-center justify-between cursor-pointer ${
                      active ? 'bg-[#241c13] border-[#f0b840]' : 'bg-[#17130e] border-white/10'
                    }`}
                  >
                    <span className="font-hud text-sm text-[#faf5eb]">{item.name}</span>
                    <span className="font-hud text-xs font-bold text-[#f5c64c]">
                      {active ? 'Equipped' : owned ? 'Wear' : `${item.price} Coins`}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <div className="text-xs font-hud font-bold text-[#f5c64c] mb-2">GOLD CHAINS</div>
            <div className="flex flex-col gap-2">
              {CHAINS.map((item) => {
                const owned = save.unlockedChains.includes(item.id);
                const active = save.selectedChain === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    disabled={!owned && save.coins < item.price}
                    onClick={() => selectOrBuyChain(item.id, item.price)}
                    className={`p-2.5 rounded-lg border flex items-center justify-between cursor-pointer ${
                      active ? 'bg-[#241c13] border-[#f0b840]' : 'bg-[#17130e] border-white/10'
                    }`}
                  >
                    <span className="font-hud text-sm text-[#faf5eb]">{item.name}</span>
                    <span className="font-hud text-xs font-bold text-[#f5c64c]">
                      {active ? 'Equipped' : owned ? 'Wear' : `${item.price} Coins`}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
