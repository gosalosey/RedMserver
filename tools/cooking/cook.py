# Builds the cook menu (vorp_crafting food recipes), the new dish items (SQL) and their eating entries (vorp_metabolism).
import re, sys, os
R = 'E:/VORPCore-Fivem/server-data/resources/[VORP]/'
IMG = R + 'vorp_inventory/html/img/items/'
# dish item, label, image to copy (or None if it has one), hunger, thirst, stamina, health, prop
D = {}
def dish(item, label, img, hunger, thirst=0, stam=100, hp=15, prop='p_cs_jerky01x'): D[item] = (label, img, hunger, thirst, stam, hp, prop)
dish('steak','Steak',None,400)
dish('seasoned_steak','Seasoned Steak','consumable_prime_beef_oregano_cooked',450,0,150,20)
dish('cooked_beef','Grilled Beef','consumable_meat_prime_beef_cooked',400)
dish('beefjerky','Beef Jerky',None,250,0,100,10)
dish('beefstew','Beef Stew','consumable_meat_greavy',600,200,200,30,'p_bowl04x_stew')
dish('consumable_steakpie','Steak Pie',None,650,0,200,30,'p_pie01x')
dish('cookedpork','Pork Chop','consumable_meat_tender_pork_cooked',400)
dish('seasoned_pork','Seasoned Pork Chop','consumable_tender_pork_thyme_cooked',450,0,150,20)
dish('porknapples','Pork Chop and Applesauce','consumable_pork_cooked',550,50,150,25)
dish('bacon','Bacon',None,300)
dish('consumable_breakfast','Breakfast',None,600,50,200,25,'p_hamsandwich01x')
dish('cookedmutton','Roast Mutton','consumable_meat_gristly_mutton_cooked',400)
dish('muttonstew','Mutton Stew','consumable_gristly_mutton_thyme_cooked',600,200,200,30,'p_bowl04x_stew')
dish('cookedbird','Roast Bird','consumable_meat_plump_bird_cooked',350)
dish('birdstew','Bird Stew','consumable_plump_bird_thyme_cooked',550,200,150,25,'p_bowl04x_stew')
dish('consumable_chickenpie','Chicken Pie',None,600,0,200,25,'p_pie01x')
dish('plainsmallgame','Cooked Game Meat','consumable_meat_game_cooked',350)
dish('consumable_game','Jerkied Game Meat',None,300,0,200,25)
dish('CookedBigGameMeat','Cooked Big Game Meat','consumable_meat_big_game_cooked',450)
dish('SaltedCookedBigGameMeat','Seasoned Big Game Meat','consumable_game_meat_oregano_cooked',500,0,150,20)
dish('cookedvenison','Venison Steak','consumable_meat_mature_venison_cooked',450)
dish('venisonroast','Venison Roast','consumable_mature_venison_thyme_cooked',650,50,200,30)
dish('cookedstringy','Cooked Stringy Meat','consumable_meat_stringy_cooked',250)
dish('cookedgamey','Cooked Gamey Meat','consumable_meat_gamey_bird_cooked',300)
dish('cookedherptile','Fried Herptile','consumable_meat_herptile_cooked',300)
dish('cookedgator','Grilled Gator','consumable_meat_exotic_bird_cooked',450)
dish('cookedfish','Grilled Fish','consumable_meat_flakey_fish_cooked',350,0,100,15,'p_cs_fishlargemouthbass01x')
dish('friedsmallfish','Pan-Fried Small Fish','consumable_meat_gritty_fish_cooked',250,0,100,10,'p_cs_fishlargemouthbass01x')
dish('cookedfishmeat','Grilled Big Fish','consumable_meat_succulent_fish_cooked',450,0,100,20,'p_cs_fishlargemouthbass01x')
dish('consumable_trout','Cooked Trout',None,400,0,100,20,'p_cs_fishlargemouthbass01x')
dish('consumable_salmon','Dried Salmon',None,400,0,150,20,'p_cs_fishlargemouthbass01x')
dish('cookedbluegil','Cooked Bluegil with Veggies',None,500,50,150,20,'p_cs_fishlargemouthbass01x')
dish('fishchips','Fish and Chips',None,550,0,150,25,'p_cs_fishlargemouthbass01x')
dish('boiledcrawfish','Boiled Crawfish','consumable_meat_crustacean_cooked',300,50,100,15)
dish('boiledegg','Boiled Egg',None,200,0,50,10,'p_bread01x')
dish('scrambledeggs','Scrambled Eggs','eggs',350,50,100,15,'p_bread01x')
dish('steakeggs',"Steak and Eggs",'consumable_prime_beef_thyme_cooked',650,50,200,30)
dish('steakveg','Steak with Veggies',None,600,50,200,30)
dish('consumable_meat_greavy','Meat Stew',None,600,200,200,30,'p_bowl04x_stew')
dish('bakedpotato','Baked Potato','potato',250,0,50,10,'p_bread01x')
dish('roastcorn','Roasted Corn','consumable_corn',200,50,50,10,'p_carrot01x')
dish('vegstew','Vegetable Stew','consumable_veggies',450,250,100,20,'p_bowl04x_stew')
dish('bread','Bread',None,250,0,50,10,'p_bread01x')
dish('consumable_applepie','Apple Pie','consumable_blueberrypie',500,0,150,20,'p_pie01x')
dish('consumable_blueberrypie','Blueberry Pie',None,500,0,150,20,'p_pie01x')

FISH_SM = ['a_c_fishbluegil_01_sm','a_c_fishbullheadcat_01_sm','a_c_fishchainpickerel_01_sm','a_c_fishperch_01_sm','a_c_fishredfinpickerel_01_sm','a_c_fishrockbass_01_sm']
FISH_MS = ['a_c_fishbullheadcat_01_ms','a_c_fishchainpickerel_01_ms','a_c_fishlargemouthbass_01_ms','a_c_fishperch_01_ms','a_c_fishredfinpickerel_01_ms','a_c_fishrockbass_01_ms','a_c_fishsmallmouthbass_01_ms']
FISHNAME = {'bluegil':'Bluegil','bullheadcat':'Bullhead','chainpickerel':'Pickerel','perch':'Perch','redfinpickerel':'Redfin Pickerel','rockbass':'Rockbass','largemouthbass':'Largemouth Bass','smallmouthbass':'Smallmouth Bass'}
def fn(f): return FISHNAME[re.match(r'a_c_fish(\w+?)_01', f).group(1)]
# recipe: text, ingredients [(item,count)], reward item, count, animation
REC = []
def rec(text, ins, out, n=1, anim='spindlecook'): REC.append((text, ins, out, n, anim))
rec('Steak', [('meat',1)], 'steak')
rec('Seasoned Steak', [('meat',1),('salt',1)], 'seasoned_steak', 1, 'knifecooking')
rec('Steak with Veggies', [('meat',1),('carrots',1),('potato',1)], 'steakveg', 1, 'knifecooking')
rec('Steak and Eggs', [('meat',1),('egg',2),('potato',1)], 'steakeggs', 1, 'knifecooking')
rec('Meat Stew', [('meat',2),('potato',1),('carrots',1),('water',1)], 'consumable_meat_greavy', 2, 'knifecooking')
rec('Grilled Beef', [('beef',1)], 'cooked_beef')
rec('Beef Jerky', [('beef',1),('salt',1)], 'beefjerky', 2, 'knifecooking')
rec('Beef Stew', [('beef',2),('potato',1),('carrots',1),('water',1)], 'beefstew', 2, 'knifecooking')
rec('Steak Pie', [('beef',1),('flour',1),('egg',1)], 'consumable_steakpie', 1, 'knifecooking')
rec('Pork Chop', [('pork',1)], 'cookedpork')
rec('Seasoned Pork Chop', [('pork',1),('salt',1)], 'seasoned_pork', 1, 'knifecooking')
rec('Pork Chop and Applesauce', [('pork',1),('apple',1)], 'porknapples', 1, 'knifecooking')
rec('Breakfast', [('pork',1),('egg',2)], 'consumable_breakfast', 1, 'knifecooking')
rec('Bacon', [('raw_bacon',1)], 'bacon')
rec('Roast Mutton', [('Mutton',1)], 'cookedmutton')
rec('Mutton Stew', [('Mutton',2),('potato',1),('carrots',1),('water',1)], 'muttonstew', 2, 'knifecooking')
rec('Roast Bird', [('bird',1)], 'cookedbird')
rec('Bird Stew', [('bird',1),('carrots',1),('corn',1),('water',1)], 'birdstew', 1, 'knifecooking')
rec('Chicken Pie', [('bird',1),('flour',1),('egg',1),('milk',1)], 'consumable_chickenpie', 1, 'knifecooking')
rec('Cooked Game Meat', [('game',1)], 'plainsmallgame')
rec('Jerkied Game Meat', [('game',1),('salt',1)], 'consumable_game', 2, 'knifecooking')
rec('Cooked Big Game Meat', [('biggame',1)], 'CookedBigGameMeat')
rec('Seasoned Big Game Meat', [('biggame',1),('salt',1)], 'SaltedCookedBigGameMeat', 1, 'knifecooking')
rec('Venison Steak', [('venison',1)], 'cookedvenison')
rec('Venison Roast', [('venison',2),('potato',1),('carrots',1)], 'venisonroast', 2, 'knifecooking')
rec('Cooked Stringy Meat', [('stringy',1)], 'cookedstringy')
rec('Cooked Gamey Meat', [('Gamey_Meat',1)], 'cookedgamey')
rec('Fried Herptile', [('herptile',1)], 'cookedherptile')
rec('Grilled Gator', [('aligatormeat',1)], 'cookedgator')
rec('Grilled Fish', [('fish',1)], 'cookedfish')
rec('Fish and Chips', [('fish',1),('potato',1)], 'fishchips', 1, 'knifecooking')
rec('Grilled Big Fish', [('fishmeat',1)], 'cookedfishmeat')
rec('Cooked Trout', [('a_c_fishrainbowtrout_01_ms',1)], 'consumable_trout')
rec('Dried Salmon', [('a_c_fishsalmonsockeye_01_ms',1),('salt',1)], 'consumable_salmon', 2, 'knifecooking')
rec('Bluegil with Veggies', [('a_c_fishbluegil_01_ms',1),('carrots',1)], 'cookedbluegil', 1, 'knifecooking')
for f in FISH_MS: rec('Grilled ' + fn(f), [(f,1)], 'cookedfish')
for f in FISH_SM: rec('Fried Small ' + fn(f), [(f,1)], 'friedsmallfish')
rec('Boiled Crawfish', [('animal_crawfish',2),('water',1)], 'boiledcrawfish')
rec('Boiled Crawfish ', [('crawfish_c',2),('water',1)], 'boiledcrawfish')
rec('Boiled Egg', [('egg',1)], 'boiledegg')
rec('Scrambled Eggs', [('egg',2),('milk',1)], 'scrambledeggs', 1, 'knifecooking')
rec('Baked Potato', [('potato',1)], 'bakedpotato')
rec('Roasted Corn', [('corn',1)], 'roastcorn')
rec('Vegetable Stew', [('carrots',1),('corn',1),('potato',1),('water',1)], 'vegstew', 2, 'knifecooking')
rec('Flour', [('wheat',3)], 'flour', 1, 'knifecooking')
rec('Bread', [('flour',1),('water',1)], 'bread', 2, 'knifecooking')
rec('Apple Pie', [('apple',2),('sugar',1),('flour',1),('egg',1)], 'consumable_applepie', 1, 'knifecooking')
rec('Blueberry Pie', [('blueberry',2),('sugar',1),('flour',1),('egg',1)], 'consumable_blueberrypie', 1, 'knifecooking')

LABEL = {}
for line in open(sys.argv[1], encoding='utf-8'):        # item<TAB>label of the whole items table
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2: LABEL[p[0]] = p[1]
LABEL.update({k: v[0] for k, v in D.items()})
for t, ins, out, n, a in REC:
    for i, _ in ins: assert i in LABEL, 'unknown ingredient ' + i
    assert out in D or out in LABEL, out

# 1) new items (only those not in the table yet)
sql = []
for k, v in D.items():
    if k not in open(sys.argv[1], encoding='utf-8').read().split():
        sql.append("INSERT IGNORE INTO items (item,label,`limit`,can_remove,type,usable,groupId,metadata,`desc`,weight) VALUES ('%s','%s',1000000,1,'item_standard',1,1,'{}','%s',0.25);" % (k, v[0].replace("'", "''"), 'Cooked food. Eat it to fill up.'))
sql.append("UPDATE items SET usable=1 WHERE item IN (%s);" % ','.join("'%s'" % k for k in D))
open('E:/VORPCore-Fivem/tools/cooking/items.sql', 'w').write('\n'.join(sql) + '\n')
# 2) pictures
import shutil
for k, v in D.items():
    if v[1] and not os.path.exists(IMG + k + '.png'): shutil.copy(IMG + v[1] + '.png', IMG + k + '.png')
# 3) recipes: drop the old food recipes and put these in
p = R + 'vorp_crafting/config.lua'; s = open(p, encoding='utf-8').read()
start = s.index('Config.Crafting = {') + len('Config.Crafting = {')
i, depth, blocks, b0 = start, 0, [], None
while True:
    c = s[i]
    if c == '{':
        if depth == 0: b0 = i
        depth += 1
    elif c == '}':
        if depth == 0: end = i; break
        depth -= 1
        if depth == 0: blocks.append((b0, i + 1))
    elif c == '-' and s[i:i+2] == '--': i = s.index('\n', i)
    i += 1
keep = [s[a:b] for a, b in blocks if 'Category = "food"' not in s[a:b]]
def lua(t, ins, out, n, a):
    desc = 'Recipe: ' + ', '.join('%dx %s' % (c, LABEL[i]) for i, c in ins)
    it = ',\n'.join('            { name = "%s", count = %d, take = true }' % (i, c) for i, c in ins)
    return ('    {\n        Text = "%s",\n        SubText = "Makes %d",\n        Desc = "%s",\n        Items = {\n%s\n        },\n        Reward = { { name = "%s", count = %d } },\n'
            '        Type = "item",\n        Job = 0,\n        Location = 0,\n        UseCurrencyMode = false,\n        CurrencyType = 0,\n        Category = "food",\n        Animation = \'%s\'\n    }') % (t, n, desc, it, out, n, a)
body = '\n' + ',\n'.join([lua(*r) for r in REC] + ['    ' + k.strip() for k in keep]) + '\n'
s = s[:start] + body + s[end:]
open(p, 'w', encoding='utf-8').write(s)
# 4) eating: add the dishes the metabolism does not know yet
p = R + 'vorp_metabolism/config.lua'; s = open(p, encoding='utf-8').read()
have = set(re.findall(r'Name = "([^"]+)"', s))
add = []
for k, (lab, img, hu, th, st, hp, prop) in D.items():
    if k in have: continue
    add.append('''    {
      Name = "%s",
      Thirst = %d,
      Hunger = %d,
      Metabolism = 200,
      Stamina = %d,
      InnerCoreHealth = %d,
      OuterCoreHealth = %d,
      InnerCoreHealthGold = 0,
      OuterCoreHealthGold = 0,
      InnerCoreStaminaGold = 0,
      OuterCoreStaminaGold = 0,
      PropName = "%s",
      Animation = "eat",
      Effect = "",
      EffectDuration = "",
      GiveBackItemLabel = "",
      GiveBackItem = "",
      GiveBackItemAmount = 1
    }''' % (k, th, hu, st, hp, hp // 2, prop))
j = s.rindex('}', 0, s.rindex('}', 0, s.rindex('}')))      # the last entry's closing brace
s = s[:j + 1] + ',\n' + ',\n'.join(add) + s[j + 1:] if add else s
open(p, 'w', encoding='utf-8').write(s)
print(len(REC), 'recipes,', len(keep), 'other recipes kept,', len(add), 'new eating entries,', len(sql) - 1, 'new items')
