import { createSlice, PayloadAction } from '@reduxjs/toolkit';
import type { RootState } from '.';
import { PREVIEW_X } from '../helpers/layout';

// What the page shows besides the inventories (fork patch, PRODUCTION-SERVER#927, #928): the player slot whose item card
// is shown (and glows), and the character preview — on when the client gave the ped to its frontend menu
// (modules/pedpreview/client.lua), at the horizontal place the game draws it.
interface ViewState {
  selectedSlot: number | null;
  pedPreview: boolean;
  pedX: number;
}

const initialState: ViewState = {
  selectedSlot: null,
  pedPreview: false,
  pedX: PREVIEW_X,
};

export const viewSlice = createSlice({
  name: 'view',
  initialState,
  reducers: {
    selectSlot(state, action: PayloadAction<number | null>) {
      state.selectedSlot = action.payload;
    },
    setPedPreview(state, action: PayloadAction<{ active: boolean; x?: number }>) {
      state.pedPreview = action.payload.active;
      if (action.payload.x !== undefined) state.pedX = action.payload.x;
    },
  },
});

export const { selectSlot, setPedPreview } = viewSlice.actions;
export const selectSelectedSlot = (state: RootState) => state.view.selectedSlot;
export const selectPedPreview = (state: RootState) => state.view;

export default viewSlice.reducer;
