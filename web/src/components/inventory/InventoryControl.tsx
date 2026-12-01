import React, { useState } from 'react';
import { useDrop } from 'react-dnd';
import { useAppDispatch, useAppSelector } from '../../store';
import { selectItemAmount, selectLeftInventory, setItemAmount } from '../../store/inventory';
import { selectSelectedSlot } from '../../store/view';
import { DragSource } from '../../typings';
import { onUse } from '../../dnd/onUse';
import { onGive } from '../../dnd/onGive';
import { Items } from '../../store/items';
import { Locale } from '../../store/locale';
import { kilograms, selectedItem } from '../../helpers/layout';
import UsefulControls from './UsefulControls';

// The item card and its actions on one line (fork patch, PRODUCTION-SERVER#927): the chosen item of the player
// (hovered or clicked last, its slot glows) with its weight, durability and description, then the amount, « Use » and
// « Give ». A button uses or gives the chosen item; dropping an item on it still does, as upstream (no `disabled`:
// the drop must reach the button even with nothing chosen).
const InventoryControl: React.FC = () => {
  const itemAmount = useAppSelector(selectItemAmount);
  const inventory = useAppSelector(selectLeftInventory);
  const slot = useAppSelector(selectSelectedSlot);
  const dispatch = useAppDispatch();
  const [infoVisible, setInfoVisible] = useState(false);

  const item = selectedItem(inventory.items, slot);
  const data = item?.name ? Items[item.name] : undefined;
  const numbers = Locale.ui_number_locale || 'en-US';
  const description = item?.metadata?.description || data?.description;

  const [, use] = useDrop<DragSource, void, any>(() => ({
    accept: 'SLOT',
    drop: (source) => {
      source.inventory === 'player' && onUse(source.item);
    },
  }));

  const [, give] = useDrop<DragSource, void, any>(() => ({
    accept: 'SLOT',
    drop: (source) => {
      source.inventory === 'player' && onGive(source.item);
    },
  }));

  const inputHandler = (event: React.ChangeEvent<HTMLInputElement>) => {
    event.target.valueAsNumber =
      isNaN(event.target.valueAsNumber) || event.target.valueAsNumber < 0 ? 0 : Math.floor(event.target.valueAsNumber);
    dispatch(setItemAmount(event.target.valueAsNumber));
  };

  return (
    <>
      <UsefulControls infoVisible={infoVisible} setInfoVisible={setInfoVisible} />
      <div className="inventory-control">
        <div className="inventory-card">
          {item ? (
            <>
              <span className="inventory-card-title">
                {item.metadata?.label || data?.label || item.name}
                <span className="inventory-card-meta">
                  {item.weight ? ` · ${kilograms(item.weight, numbers)} ${Locale.ui_kg || 'kg'}` : ''}
                  {item.durability !== undefined ? ` · ${Math.round(item.durability)} %` : ''}
                  {item.count && item.count > 1 ? ` · ×${item.count}` : ''}
                </span>
              </span>
              {description && <span className="inventory-card-description">{description}</span>}
            </>
          ) : (
            <span className="inventory-card-description">{Locale.ui_pick_item}</span>
          )}
        </div>
        <div className="inventory-control-wrapper">
          <input
            className="inventory-control-input"
            type="number"
            aria-label={Locale.ui_amount}
            defaultValue={itemAmount}
            onChange={inputHandler}
            min={0}
          />
          <button
            className="inventory-control-button inventory-control-primary"
            ref={use}
            aria-disabled={!item}
            onClick={() => item && onUse(item)}
          >
            {Locale.ui_use || 'Use'}
          </button>
          <button className="inventory-control-button" ref={give} aria-disabled={!item} onClick={() => item && onGive(item)}>
            {Locale.ui_give || 'Give'}
          </button>
          <button className="useful-controls-button" aria-label={Locale.ui_usefulcontrols} onClick={() => setInfoVisible(true)}>
            <svg xmlns="http://www.w3.org/2000/svg" height="1.4em" viewBox="0 0 524 524">
              <path d="M256 512A256 256 0 1 0 256 0a256 256 0 1 0 0 512zM216 336h24V272H216c-13.3 0-24-10.7-24-24s10.7-24 24-24h48c13.3 0 24 10.7 24 24v88h8c13.3 0 24 10.7 24 24s-10.7 24-24 24H216c-13.3 0-24-10.7-24-24s10.7-24 24-24zm40-208a32 32 0 1 1 0 64 32 32 0 1 1 0-64z" />
            </svg>
          </button>
        </div>
      </div>
    </>
  );
};

export default InventoryControl;
