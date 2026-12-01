import React from 'react';
import { useAppSelector } from '../../store';
import { selectLeftInventory } from '../../store/inventory';
import { selectPedPreview } from '../../store/view';
import { Items } from '../../store/items';
import { Locale } from '../../store/locale';
import { WORN_LABELS, WORN_LEFT, WORN_RIGHT, wornCount, wornSlots } from '../../helpers/layout';
import InventorySlot from './InventorySlot';
import type { Inventory, Slot } from '../../typings';

// The worn panel (fork patch, PRODUCTION-SERVER#928): the player's 14 worn slots (31–44, read by the clothing resource)
// in two columns around the character. With the live preview on, the middle stays empty and see-through: the game draws
// the player's ped there (its frontend menu, modules/pedpreview/client.lua) — one fixed view, no button to turn or zoom.
// Without it (preview off or not ready), a silhouette stands there. Dropping a piece on its slot wears it, dragging it
// out takes it off: the swap goes through the server as any other move.

const WornRow: React.FC<{ item: Slot; inventory: Inventory; side: 'left' | 'right' }> = ({ item, inventory, side }) => {
  const label = item.name ? item.metadata?.label || Items[item.name]?.label || item.name : '—';

  return (
    <div className={`worn-row worn-row-${side}${item.name ? ' worn-row-filled' : ''}`}>
      <InventorySlot
        item={item}
        inventoryType={inventory.type}
        inventoryGroups={inventory.groups}
        inventoryId={inventory.id}
      />
      <div className="worn-row-text">
        <span className="worn-row-kind">{Locale[WORN_LABELS[item.slot]] || ''}</span>
        <span className="worn-row-label">{label}</span>
      </div>
    </div>
  );
};

const WornPanel: React.FC = () => {
  const inventory = useAppSelector(selectLeftInventory);
  const { pedPreview } = useAppSelector(selectPedPreview);

  if (inventory.type !== 'player') return null;

  return (
    <section className={`inventory-worn${pedPreview ? ' inventory-worn-live' : ''}`}>
      <header className="inventory-worn-header">
        <span className="inventory-worn-title">{Locale.ui_worn}</span>
        <span className="inventory-worn-count">
          {inventory.label ? `${inventory.label} · ` : ''}
          {wornCount(inventory.items)} / {WORN_LEFT.length + WORN_RIGHT.length}
        </span>
      </header>
      <div className="inventory-worn-body">
        <div className="worn-column worn-column-left">
          {wornSlots(inventory.items, WORN_LEFT).map((item) => (
            <WornRow key={`worn-${item.slot}`} item={item} inventory={inventory} side="left" />
          ))}
        </div>
        <div className="worn-character" aria-hidden="true">
          {!pedPreview && <img className="worn-silhouette" src="../images/char.png" alt="" />}
        </div>
        <div className="worn-column worn-column-right">
          {wornSlots(inventory.items, WORN_RIGHT).map((item) => (
            <WornRow key={`worn-${item.slot}`} item={item} inventory={inventory} side="right" />
          ))}
        </div>
      </div>
    </section>
  );
};

export default WornPanel;
