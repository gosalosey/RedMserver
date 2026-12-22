-- Paint cans for the building script (sb_settlement): one per color, plus the stripper (back to natural wood).
-- Adds items only; nothing is changed or removed.
INSERT IGNORE INTO `items` (`item`, `label`, `limit`, `can_remove`, `type`, `usable`, `desc`, `weight`) VALUES
('paint_walnut',   'Paint: Dark Walnut Stain', 100, 1, 'item_standard', 1, 'Paints 10 of your plank walls, gables, doors or rails. Use it, look at the wood, press G.', 0.50),
('paint_red',      'Paint: Barn Red',          100, 1, 'item_standard', 1, 'Paints 10 of your plank walls, gables, doors or rails. Use it, look at the wood, press G.', 0.50),
('paint_white',    'Paint: Whitewash',         100, 1, 'item_standard', 1, 'Paints 10 of your plank walls, gables, doors or rails. Use it, look at the wood, press G.', 0.50),
('paint_gray',     'Paint: Weathered Gray',    100, 1, 'item_standard', 1, 'Paints 10 of your plank walls, gables, doors or rails. Use it, look at the wood, press G.', 0.50),
('paint_green',    'Paint: Deep Green',        100, 1, 'item_standard', 1, 'Paints 10 of your plank walls, gables, doors or rails. Use it, look at the wood, press G.', 0.50),
('paint_stripper', 'Paint Stripper',           100, 1, 'item_standard', 1, 'Takes the paint off 10 pieces, back to natural wood. Use it, look at the wood, press G.', 0.50);
-- The painted color of each building piece (empty = natural wood). The script also adds this itself if missing.
ALTER TABLE `sb_settlement_pieces` ADD COLUMN IF NOT EXISTS `paint` VARCHAR(16) NULL;
