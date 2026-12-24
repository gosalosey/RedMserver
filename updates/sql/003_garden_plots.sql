-- Garden plots for farming (sb_farming): small, medium and large. Adds items only; nothing is changed or removed.
INSERT IGNORE INTO `items` (`item`, `label`, `limit`, `can_remove`, `type`, `usable`, `desc`, `weight`) VALUES
('garden_plot_small',  'Small Garden Plot',  5, 1, 'item_standard', 1, 'Use it to place a 2 x 2 garden plot. Look at it and press Left Alt to plant and water.', 3.00),
('garden_plot_medium', 'Medium Garden Plot', 5, 1, 'item_standard', 1, 'Use it to place a 3 x 3 garden plot. Look at it and press Left Alt to plant and water.', 5.00),
('garden_plot_large',  'Large Garden Plot',  5, 1, 'item_standard', 1, 'Use it to place a 4 x 4 garden plot. Look at it and press Left Alt to plant and water.', 8.00);
