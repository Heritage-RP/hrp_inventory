import React, { useState } from 'react';
import useNuiEvent from '../../hooks/useNuiEvent';
import InventoryControl from './InventoryControl';
import InventoryHotbar from './InventoryHotbar';
import { useAppDispatch, useAppSelector } from '../../store';
import { refreshSlots, setAdditionalMetadata, setupInventory } from '../../store/inventory';
import { useExitListener } from '../../hooks/useExitListener';
import type { Inventory as InventoryProps } from '../../typings';
import RightInventory from './RightInventory';
import LeftInventory from './LeftInventory';
import WornPanel from './WornPanel';
import Tooltip from '../utils/Tooltip';
import { closeTooltip } from '../../store/tooltip';
import InventoryContext from './InventoryContext';
import { closeContextMenu } from '../../store/contextMenu';
import { selectPedPreview, selectSlot } from '../../store/view';
import Fade from '../utils/transitions/Fade';
import { PED_BAND, middleLayout } from '../../helpers/layout';

// The middle column's place top to bottom (fractions of the screen height, helpers/layout.ts): fixed, the game draws
// the ped at the same height whatever the page shows.
const MIDDLE = middleLayout();
const LAYOUT_VARS = {
  '--inv-worn-top': MIDDLE.panelTop,
  '--inv-worn-body-h': MIDDLE.bodyBottom - MIDDLE.bodyTop,
  '--inv-ped-h': PED_BAND.bottom - PED_BAND.top,
};

// Layout of the fork (PRODUCTION-SERVER#927, #928): three see-through panels over the game — the player's grid, the worn
// panel with the item card under it, the other inventory. The middle column stands where the game draws the player's
// ped (`--inv-ped-x`, a fraction of the screen width the client sends, convar `inventory:pedx`), the two grids on
// either side of it. Vertically the worn slots span the ped, its feet included, and the item card stands under it
// (`--inv-worn-*`); the three panels share the same top.
const Inventory: React.FC = () => {
  const [inventoryVisible, setInventoryVisible] = useState(false);
  const dispatch = useAppDispatch();
  const { pedX } = useAppSelector(selectPedPreview);

  useNuiEvent<boolean>('setInventoryVisible', setInventoryVisible);
  useNuiEvent<false>('closeInventory', () => {
    setInventoryVisible(false);
    dispatch(closeContextMenu());
    dispatch(closeTooltip());
    dispatch(selectSlot(null));
  });
  useExitListener(setInventoryVisible);

  useNuiEvent<{
    leftInventory?: InventoryProps;
    rightInventory?: InventoryProps;
  }>('setupInventory', (data) => {
    dispatch(setupInventory(data));
    !inventoryVisible && setInventoryVisible(true);
  });

  useNuiEvent('refreshSlots', (data) => dispatch(refreshSlots(data)));

  useNuiEvent('displayMetadata', (data: Array<{ metadata: string; value: string }>) => {
    dispatch(setAdditionalMetadata(data));
  });

  return (
    <>
      <Fade in={inventoryVisible}>
        <div className="inventory-wrapper" style={{ ...LAYOUT_VARS, '--inv-ped-x': pedX } as React.CSSProperties}>
          <div className="inventory-column inventory-column-left">
            <LeftInventory />
          </div>
          <div className="inventory-column inventory-column-middle">
            <WornPanel />
            <InventoryControl />
          </div>
          <div className="inventory-column inventory-column-right">
            <RightInventory />
          </div>
          <Tooltip />
          <InventoryContext />
        </div>
      </Fade>
      <InventoryHotbar />
    </>
  );
};

export default Inventory;
