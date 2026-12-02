import InventoryComponent from './components/inventory';
import useNuiEvent from './hooks/useNuiEvent';
import { Items } from './store/items';
import { Locale } from './store/locale';
import { setImagePath } from './store/imagepath';
import { setupInventory } from './store/inventory';
import { Inventory } from './typings';
import { useAppDispatch } from './store';
import { debugData } from './utils/debugData';
import { isEnvBrowser } from './utils/misc';
import DragPreview from './components/utils/DragPreview';
import { fetchNui } from './utils/fetchNui';
import { useDragDropManager } from 'react-dnd';
import KeyPress from './components/utils/KeyPress';
import { applyTheme, type UiTheme } from './theme';
import { setPedPreview } from './store/view';
import { previewX } from './helpers/layout';

debugData([
  {
    action: 'setupInventory',
    data: {
      leftInventory: {
        id: 'test',
        type: 'player',
        slots: 44,
        label: 'Bob Smith',
        weight: 3000,
        maxWeight: 5000,
        items: [
          {
            slot: 1,
            name: 'iron',
            weight: 3000,
            metadata: {
              description: `name: Svetozar Miletic  \n Gender: Male`,
              ammo: 3,
              mustard: '60%',
              ketchup: '30%',
              mayo: '10%',
            },
            count: 5,
          },
          { slot: 2, name: 'powersaw', weight: 0, count: 1, metadata: { durability: 75 } },
          { slot: 3, name: 'copper', weight: 100, count: 12, metadata: { type: 'Special' } },
          {
            slot: 4,
            name: 'water',
            weight: 100,
            count: 1,
            metadata: { description: 'Generic item description' },
          },
          { slot: 5, name: 'water', weight: 100, count: 1 },
          { slot: 31, name: 'hat', weight: 200, count: 1, metadata: { label: 'Casquette usée' } },
          { slot: 33, name: 'jacket', weight: 900, count: 1, metadata: { label: 'Veste en cuir' } },
          { slot: 36, name: 'pants', weight: 600, count: 1, metadata: { label: 'Pantalon cargo' } },
          { slot: 37, name: 'shoes', weight: 700, count: 1, metadata: { label: 'Bottes de marche' } },
          { slot: 43, name: 'watch', weight: 100, count: 1 },
          {
            slot: 6,
            name: 'backwoods',
            weight: 100,
            count: 1,
            metadata: {
              label: 'Russian Cream',
              imageurl: 'https://i.imgur.com/2xHhTTz.png',
            },
          },
        ],
      },
      rightInventory: {
        id: 'shop',
        type: 'crafting',
        slots: 5000,
        label: 'Bob Smith',
        weight: 3000,
        maxWeight: 5000,
        items: [
          {
            slot: 1,
            name: 'lockpick',
            weight: 500,
            price: 300,
            ingredients: {
              iron: 5,
              copper: 12,
              powersaw: 0.1,
            },
            metadata: {
              description: 'Simple lockpick that breaks easily and can pick basic door locks',
            },
          },
        ],
      },
    },
  },
  // the character preview: in a browser, `?pedPreview=1` shows the see-through middle the game fills in
  {
    action: 'setPedPreview',
    data: { active: new URLSearchParams(window.location.search).get('pedPreview') === '1', x: 0.5 },
  },
]);

// In a browser (development, screenshots): the texts of `?locale=<code>` (fr by default), as the client's `init` sends
// them, and the item labels of that locale (`items`, which the client resolves into the item list it sends)
if (import.meta.env.DEV && isEnvBrowser()) {
  const code = new URLSearchParams(window.location.search).get('locale') === 'en' ? 'en' : 'fr';
  (code === 'en' ? import('../../locales/en.json') : import('../../locales/fr.json')).then(({ default: texts }) => {
    const { items, ...rest }: { items?: Record<string, string> } & Record<string, unknown> = texts;
    for (const [name, text] of Object.entries(rest)) {
      if (name.startsWith('ui_') && typeof text === 'string') Locale[name] = text;
    }
    for (const [name, label] of Object.entries(items ?? {})) {
      Items[name] = { name, stack: true, usable: true, close: true, count: 0, ...Items[name], label };
    }
  });
}

const App: React.FC = () => {
  const dispatch = useAppDispatch();
  const manager = useDragDropManager();

  useNuiEvent<{
    locale: { [key: string]: string };
    items: typeof Items;
    leftInventory: Inventory;
    imagepath: string;
    theme?: UiTheme | string;
  }>('init', ({ locale, items, leftInventory, imagepath, theme }) => {
    for (const name in locale) Locale[name] = locale[name];
    for (const name in items) Items[name] = items[name];

    if (theme !== undefined) applyTheme(theme);
    setImagePath(imagepath);
    dispatch(setupInventory({ leftInventory }));
  });

  useNuiEvent<UiTheme | string>('setTheme', applyTheme);

  // fork patch (PRODUCTION-SERVER#928): the client gave the player's ped to its frontend menu, or took it back
  useNuiEvent<{ active: boolean; x?: unknown }>('setPedPreview', ({ active, x }) => {
    dispatch(setPedPreview({ active: active === true, x: previewX(x) }));
  });

  fetchNui('uiLoaded', {});

  useNuiEvent('closeInventory', () => {
    manager.dispatch({ type: 'dnd-core/END_DRAG' });
  });

  return (
    <div className="app-wrapper">
      <InventoryComponent />
      <DragPreview />
      <KeyPress />
    </div>
  );
};

addEventListener("dragstart", function(event) {
  event.preventDefault()
})

export default App;
