-- Cigarettes, cigars and chewing tobacco. The animations and models are the game's own.
Config = {}
Config.Stamina = true               -- every drag gives a little stamina back

local SMOKE, WANDER = 'amb_rest@world_human_smoking@', 'amb_rest@world_human_smoke_cigar@male_a@'
local CHEW = 'amb_misc@world_human_chew_tobacco@'
local FINGER = 'SKEL_R_Finger13'

-- a clip is { dict, name }. hold = { bone, x, y, z, turn x, turn y, turn z }: how the thing sits in the hand
Config.Items = {
    cigarette = {
        name = 'cigarette', prop = 'p_cigarette01x', puffs = 8, stamina = 3,
        verb = 'Take a drag', last = 'You finished your cigarette.', smoke = 'ent_anim_cig_smoke',
        breath = 'ent_anim_cig_exhale_mth', fx = 'anm_smoking', when = .62,
        male = {
            light = { SMOKE .. 'male_c@stand_enter', 'enter_back_rf' }, lightTime = 6400,
            steps = {           -- ms into lighting up: from the pocket to the hand, to the lips for the match, and back to the hand
                { 1000, FINGER, 0.03, -0.01, 0.0, 0.0, 90.0, 0.0 },
                { 2000, 'skel_head', -0.017, 0.1, -0.01, 0.0, 90.0, -90.0 },
                { 5000, FINGER, 0.017, -0.01, -0.01, 0.0, 120.0, 10.0 },
            },
            hold = { FINGER, 0.017, -0.01, -0.01, 0.0, 120.0, 10.0 },
            base = { SMOKE .. 'male_c@base', 'base' }, puffs = { { SMOKE .. 'male_c@idle_a', 'idle_a' } },
            away = { SMOKE .. 'male_a@stand_exit', 'exit_back' }, drop = 2800, awayTime = 4300,
        },
        female = {
            hold = { FINGER, 0.01, 0.0, 0.01, 0.0, -160.0, -130.0 },
            base = { SMOKE .. 'female_c@base', 'base' }, puffs = { { SMOKE .. 'female_c@idle_b', 'idle_f' }, { SMOKE .. 'female_c@idle_a', 'idle_a' } },
            light = { SMOKE .. 'female_c@idle_a', 'idle_a' }, lightTime = 6000,
            away = { SMOKE .. 'female_b@trans', 'b_trans_fire_stand_a' }, drop = 3800, awayTime = 4600,
        },
    },
    cigar = {
        name = 'cigar', prop = 'p_cigar01x', puffs = 12, stamina = 4,
        verb = 'Puff on the cigar', last = 'You finished your cigar.', smoke = 'ent_anim_cig_smoke_cigar',
        breath = 'ent_anim_cig_exhale_mth', fx = 'anm_smoking', when = .6,
        male = {
            hold = { 'SKEL_R_Finger12', 0.01, -0.005, 0.0155, 0.024, 300.0, -40.0 },
            light = { WANDER .. 'idle_a', 'idle_a' }, lightTime = 6000,
            base = { WANDER .. 'base', 'base' },
            puffs = { { WANDER .. 'idle_b', 'idle_d' }, { WANDER .. 'idle_a', 'idle_b' }, { WANDER .. 'idle_a', 'idle_c' } },
            away = { SMOKE .. 'male_a@stand_exit', 'exit_back' }, drop = 2800, awayTime = 4300,
        },
    },
    chewingtobacco = {
        name = 'chewing tobacco', prop = 's_tobaccotin01x', puffs = 6, stamina = 4, tin = true,
        verb = 'Chew and spit', last = 'The tobacco has no taste left. You spat it out.',
        breath = 'ent_anim_saliva_tobacco_spit', fx = 'anm_spit', when = .7,
        male = {
            hold = { FINGER, 0.0, -0.05, 0.02, 30.0, 180.0, 0.0 },
            light = { CHEW .. 'male_a@stand_enter', 'enter_back' }, lightTime = 12000, tinFrom = 2500, tinTo = 8500,
            base = { CHEW .. 'male_a@base', 'base' },
            puffs = { { CHEW .. 'male_a@idle_a', 'idle_a' }, { CHEW .. 'male_a@idle_a', 'idle_b' }, { CHEW .. 'male_a@idle_a', 'idle_c' }, { CHEW .. 'male_a@idle_b', 'idle_d' } },
            away = { CHEW .. 'male_b@idle_b', 'idle_d' }, awayTime = 5500,
        },
    },
}
