# python make_gather_catalog.py <object_list.lua> <old tree config> <old rock config> <out.lua>
# Every tree, log, stump and rock model in the game, with a name, a class (what it gives) and a size.
import re, sys
names = set(x.lower() for x in re.findall(r'=\s*"([^"]+)"', open(sys.argv[1], encoding='utf8').read()))
def old(f, key):
    s = open(f, encoding='utf8').read(); s = s[s.index(key):]
    return set(x.lower() for x in re.findall(r'^\s*"([^"]+)"', s, re.M))
T = set(n for n in names if re.match(r'(p_tree_|p_treestump|rdr2_tree_|s_tree_stump|s_hangingtree_|p_sap_|p_cs_tree|cs_p_tree_log|cs_only_p_tree_log|canoetreetrunk)', n)) | old(sys.argv[2], 'Config.Trees')
T = set(n for n in T if not re.search(r'cactus|decal|rope|branch_?\d|hangingtreebranch|branchswamp|grave|ropeswing', n) or n in old(sys.argv[2], 'Config.Trees'))
R = set(n for n in names if re.match(r'(alp|bgv|cumb|dak|gap|gri|grp|gua|hea|old_hen|rio_red|roa|sca|tal|pun)_(int_)?(rock|rubble)|p_int_rock|proc_(medrock|rock_lakebed|searock|snowrock)|prop_(proc_rock|screerock)|mp_(roa|sca)_rock|mp_p_rock_mssgry|reg_bgv_rock|s_gri_rock|s_rock_beechers|p_gen_rockcluster', n)) | old(sys.argv[3], 'Config.Rocks')
R = set(n for n in R if 'lod' not in n.split('_'))
SPECIES = [('stump', 'Stump', None), ('newburnt|burnt', 'Burnt Pine', 'soft'), ('lodgepole', 'Lodgepole Pine', 'soft'), ('longleaf', 'Longleaf Pine', 'soft'), ('ponderosa', 'Ponderosa Pine', 'soft'),
    ('whitepine', 'White Pine', 'soft'), ('pine', 'Pine', 'soft'), ('douglasfir', 'Douglas Fir', 'soft'), ('fir', 'Fir', 'soft'), ('cedar', 'Cedar', 'soft'), ('juniper', 'Juniper', 'soft'), ('redwood', 'Redwood', 'soft'),
    ('cypress', 'Cypress', 'soft'), ('poplar', 'Poplar', 'soft'), ('cottonwood', 'Cottonwood', 'soft'), ('willow', 'Willow', 'soft'), ('birch', 'Birch', 'hard'), ('maple', 'Maple', 'hard'), ('hickory', 'Hickory', 'hard'),
    ('beech', 'Beech', 'hard'), ('sycamore', 'Sycamore', 'hard'), ('oak', 'Oak', 'hard'), ('magnolia', 'Magnolia', 'hard'), ('mangrove', 'Mangrove', 'hard'), ('banyan', 'Banyan', 'hard'), ('mesquite', 'Mesquite', 'hard'),
    ('olive', 'Russian Olive', 'hard'), ('apple', 'Apple Tree', 'hard'), ('orange', 'Orange Tree', 'hard'), ('jacada', 'Jacaranda', 'hard'), ('rata', 'Rata', 'hard'), ('palm', 'Palm', 'palm'), ('banana', 'Banana Tree', 'palm'),
    ('bamboo', 'Bamboo', 'palm'), ('joshua', 'Joshua Tree', 'palm'), (r'_log_|fallen|trunk|treefallen', 'Fallen Log', 'soft'), ('lightning|brokentree|dead', 'Dead Tree', 'soft'), ('.', 'Tree', 'soft')]
def tree(n):
    label, cls = next((l, c) for p, l, c in SPECIES if re.search(p, n))
    if cls is None: cls = next(c for p, l, c in SPECIES[1:] if re.search(p, n))
    log = re.search(r'_log_|fallen|trunk', n)
    if log and label not in ('Fallen Log', 'Burnt Pine', 'Stump'): label += ' Log'
    size = 1 if re.search(r'stump|sap(_|ling|$)|_sm(_|$)|branch|knees', n) else 3 if re.search(r'_lg|redwood_05(_mf)?$|angel_oak|banyan', n) else 2
    return label, cls, size
def rock(n):
    cls, label = ('mountain', 'Mountain Rock') if re.match(r'alp|cumb|dak|gri|grp|old_hen|tal|s_gri|proc_snow|p_int', n) else ('desert', 'Desert Rock') if re.match(r'rio_red|gap|hea|sca|pun|mp_sca', n) else ('lowland', 'Rock')
    size = 1 if re.search(r'scree|stones|medrock|lakebed|rubble_rock|_s_|rockpile|deb', n) else 3 if re.search(r'hero|wall|shelve|large', n) else 2
    return label, cls, size
with open(sys.argv[4], 'w', newline='\n') as f:
    f.write('-- made by tools/make_gather_catalog.py: model = { name, what kind (Config.Yields), size 1-3 }\nCatalog = { tree = {}, rock = {} }\n')
    for kind, S, fn in (('tree', T, tree), ('rock', R, rock)):
        f.write('for _, v in ipairs({\n'); by = {}
        for n in sorted(S): by.setdefault(fn(n), []).append(n)
        for (l, c, s), ns in sorted(by.items()): f.write("    { '%s', '%s', %d, '%s' },\n" % (l, c, s, ' '.join(ns)))
        f.write("}) do for m in v[4]:gmatch('%%S+') do Catalog.%s[joaat(m) & 0xFFFFFFFF] = { name = v[1], class = v[2], size = v[3] } end end\n" % kind)
    print(len(T), 'trees', len(R), 'rocks', 'old trees', len(old(sys.argv[2], 'Config.Trees')), 'old rocks', len(old(sys.argv[3], 'Config.Rocks')))
