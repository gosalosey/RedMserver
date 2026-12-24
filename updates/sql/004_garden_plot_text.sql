-- Garden plots open with G now (not Left Alt): fix the item descriptions. Only these three items' text changes.
UPDATE `items` SET `desc` = 'Use it to place a 2 x 2 garden plot. Walk up to it and press G to plant and water.' WHERE `item` = 'garden_plot_small';
UPDATE `items` SET `desc` = 'Use it to place a 3 x 3 garden plot. Walk up to it and press G to plant and water.' WHERE `item` = 'garden_plot_medium';
UPDATE `items` SET `desc` = 'Use it to place a 4 x 4 garden plot. Walk up to it and press G to plant and water.' WHERE `item` = 'garden_plot_large';
