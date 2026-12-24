-- Farming rebuild (sb_farming): new crops, their seeds and their produce.
-- Adds items only; nothing is changed or removed. The script makes its own tables (sb_farm_plots, sb_farm_plants).
INSERT IGNORE INTO `items` (`item`, `label`, `limit`, `can_remove`, `type`, `usable`, `desc`, `weight`) VALUES
('tomatoseed',     'Tomato Seed',      100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('watermelonseed', 'Watermelon Seed',  100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('pumpkinseed',    'Pumpkin Seed',     100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('squashseed',     'Squash Seed',      100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('lettuceseed',    'Lettuce Seed',     100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('broccoliseed',   'Broccoli Seed',    100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('artichokeseed',  'Artichoke Seed',   100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('wheatseed',      'Wheat Seed',       100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('cottonseed',     'Cotton Seed',      100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('tobaccoseed',    'Tobacco Seed',     100, 1, 'item_standard', 1, 'Plant it in a worked garden bed: use it standing on the bed.', 0.05),
('tomato',         'Tomato',           100, 1, 'item_standard', 1, 'A ripe garden tomato.', 0.20),
('watermelon',     'Watermelon',        20, 1, 'item_standard', 1, 'A heavy, sweet watermelon. Good on a hot day.', 2.00),
('pumpkin',        'Pumpkin',           20, 1, 'item_standard', 0, 'A big orange pumpkin, for cooking and baking.', 2.50),
('squash',         'Squash',            50, 1, 'item_standard', 1, 'A garden squash.', 0.60),
('lettuce',        'Lettuce',           50, 1, 'item_standard', 1, 'A fresh head of lettuce.', 0.30),
('broccoli',       'Broccoli',          50, 1, 'item_standard', 1, 'A head of garden broccoli.', 0.30),
('artichoke',      'Artichoke',         50, 1, 'item_standard', 1, 'A garden artichoke.', 0.30),
('tobacco',        'Tobacco Leaf',     100, 1, 'item_standard', 0, 'A cured tobacco leaf.', 0.10);
