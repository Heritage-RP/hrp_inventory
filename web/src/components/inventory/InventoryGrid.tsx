import React, { useEffect, useMemo, useState } from 'react';
import { Inventory } from '../../typings';
import WeightGauge from '../utils/WeightGauge';
import InventorySlot from './InventorySlot';
import { getTotalWeight } from '../../helpers';
import { gridSlots, kilograms } from '../../helpers/layout';
import { useAppSelector } from '../../store';
import { useIntersection } from '../../hooks/useIntersection';
import { Locale } from '../../store/locale';

const PAGE_SIZE = 30;

// One inventory panel (fork patch, PRODUCTION-SERVER#927): title and weight, segmented gauge, the grid. A player's worn
// slots (31–44) are not in its grid: the worn panel draws them around the character (WornPanel.tsx).
const InventoryGrid: React.FC<{ inventory: Inventory; hint?: boolean }> = ({ inventory, hint }) => {
  const weight = useMemo(
    () => (inventory.maxWeight !== undefined ? Math.floor(getTotalWeight(inventory.items) * 1000) / 1000 : 0),
    [inventory.maxWeight, inventory.items]
  );
  const slots = useMemo(() => gridSlots(inventory.type, inventory.items), [inventory.type, inventory.items]);
  const [page, setPage] = useState(0);
  const { ref, entry } = useIntersection({ threshold: 0.5 });
  const isBusy = useAppSelector((state) => state.inventory.isBusy);
  const numbers = Locale.ui_number_locale || 'en-US';

  useEffect(() => {
    if (entry && entry.isIntersecting) {
      setPage((prev) => ++prev);
    }
  }, [entry]);

  const title =
    inventory.type === 'player' ? Locale.ui_on_you || Locale.ui_inventory : inventory.label ?? Locale.ui_other;

  return (
    <section
      className={`inventory-panel inventory-panel-${inventory.type === 'player' ? 'player' : 'other'}`}
      style={{ pointerEvents: isBusy ? 'none' : 'auto' }}
    >
      <header className="inventory-panel-header">
        <span className="inventory-panel-title">{title}</span>
        {!!inventory.maxWeight && (
          <span className="inventory-panel-weight">
            {kilograms(weight, numbers)} / {kilograms(inventory.maxWeight, numbers)} {Locale.ui_kg || 'kg'}
          </span>
        )}
      </header>
      <WeightGauge weight={weight} maxWeight={inventory.maxWeight} />
      <div className="inventory-grid-container">
        {slots.slice(0, (page + 1) * PAGE_SIZE).map((item, index) => (
          <InventorySlot
            key={`${inventory.type}-${inventory.id}-${item.slot}`}
            item={item}
            ref={index === (page + 1) * PAGE_SIZE - 1 ? ref : null}
            inventoryType={inventory.type}
            inventoryGroups={inventory.groups}
            inventoryId={inventory.id}
          />
        ))}
      </div>
      {hint && <span className="inventory-panel-hint">{Locale.ui_hint}</span>}
    </section>
  );
};

export default InventoryGrid;
