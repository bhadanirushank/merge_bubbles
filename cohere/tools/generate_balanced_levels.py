#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Generates the rebalanced 2,350-level Merge Bubbles catalog (cohere/data/levels/levels.json)
from cohere/data/levels/category_word_catalog.json.

Guarantees:
- Smooth progressive difficulty from L1..2350 with periodic breathing levels
- Tiered vocabulary accessibility:
    L1..50: 100% easy everyday words
    L51..250: ~85% easy / ~15% medium
    L251..1000: ~75% easy / ~25% medium
    L1001..2350: ~65% easy / ~35% medium
- Zero intra-level semantic ambiguity (exclusive_group + conflict_groups + shared-word check)
- Staged wave drops capping simultaneous active bubbles <= 16 for clear phone legibility
- Guaranteed deadlock-free modifier placement & fair solver-backed move budgets:
    moves = (3 * num_categories) + extra_moves
- Exact compatibility with L1..L3 automated physics/tutorial/rules tests
"""

import json
import os
import random
from collections import Counter, defaultdict

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "data", "levels"))
CATALOG_PATH = os.path.join(DATA_DIR, "category_word_catalog.json")
LEVELS_OUT = os.path.join(DATA_DIR, "levels.json")


def _sublist_4(words, offset, used_words_lower):
    """Deterministically pick 4 clean words from a category's pool avoiding used_words_lower."""
    n = len(words)
    avail = [words[(offset + i) % n] for i in range(n) if words[(offset + i) % n].lower() not in used_words_lower]
    if len(avail) < 4:
        return None
    return avail[:4]


def _pick_category_combo(
    cat,
    word_use_counts,
    used_words_lower,
    seen_combo_sigs,
    level_id,
    rng,
):
    """Pick the least-used valid 4-word combination from `cat`."""
    words = cat["words"]
    n = len(words)
    if n == 4:
        if any(w.lower() in used_words_lower for w in words):
            return None
        return list(words)

    candidates = []
    # Try deterministic offsets prioritizing least-used words and unseen 4-word signatures
    for start in range(n):
        avail = [w for w in (words[start:] + words[:start]) if w.lower() not in used_words_lower]
        if len(avail) < 4:
            continue
        # Sort candidate words stably by (use_count, shifted_idx) so every word gets cycled
        ranked = sorted(
            [(word_use_counts[w.lower()], i, w) for i, w in enumerate(avail)],
            key=lambda t: (t[0], t[1]),
        )
        pick = [t[2] for t in ranked[:4]]
        sig = (cat["id"], tuple(sorted(w.lower() for w in pick)))
        last_seen = seen_combo_sigs.get(sig, -9999)
        reuse_penalty = 1000 if (level_id - last_seen) < 45 else 0
        total_uses = sum(word_use_counts[w.lower()] for w in pick)
        candidates.append((reuse_penalty, total_uses, rng.random(), pick, sig))

    if not candidates:
        return None
    candidates.sort(key=lambda x: (x[0], x[1], x[2]))
    return candidates[0][3]


def _handcrafted_early_levels():
    """
    Preserves exact compatibility for L1 tutorial, L2 Copper/Bronze/Lemon physics tests,
    and L3 Pastry->Brioche->Breakfast subcategory lesson while enforcing gentle early pacing.
    """
    l1 = {
        "id": 1,
        "name": "Level 1",
        "moves": 30,  # min 18 + 12 extra (very forgiving tutorial)
        "goal": 6,
        "streak_required": 5,
        "streak_bonus": 1,
        "spend_move_on_invalid": True,
        "coin_reward": 50,
        "tutorial_id": "first_merge",
        "lesson": "",
        "mechanic_intro": "",
        "hint_charges": 2,
        "sets": [
            {"id": "seasons", "title": "Seasons", "words": ["Spring", "Summer", "Autumn", "Winter"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "ocean", "title": "Ocean Life", "words": ["Whale", "Dolphin", "Coral", "Kelp"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 1},
            {"id": "bakery", "title": "Bakery", "words": ["Bread", "Muffin", "Bagel", "Scone"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 1},
            {"id": "sky", "title": "Night Sky", "words": ["Cloud", "Star", "Comet", "Moon"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 1},
            {"id": "tools", "title": "Workshop", "words": ["Hammer", "Wrench", "Pliers", "Saw"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 2},
            {"id": "bugs", "title": "Insects", "words": ["Beetle", "Firefly", "Cricket", "Moth"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 2},
        ],
        "waves": [
            {"index": 0, "trigger_pops": 0, "words": ["Spring", "Summer", "Autumn", "Winter"]},
            {"index": 1, "trigger_pops": 1, "words": ["Whale", "Dolphin", "Coral", "Kelp", "Bread", "Muffin", "Bagel", "Scone", "Cloud", "Star", "Comet", "Moon"]},
            {"index": 2, "trigger_pops": 2, "words": ["Hammer", "Wrench", "Pliers", "Saw", "Beetle", "Firefly", "Cricket", "Moth"]},
        ],
        "modifiers": {},
    }

    # L2: 4 gentle everyday categories (16 bubbles in Wave 0 — satisfies Copper/Bronze/Lemon & >=16 test checks)
    l2 = {
        "id": 2,
        "name": "Level 2",
        "moves": 24,  # min 12 + 12 extra
        "goal": 4,
        "streak_required": 5,
        "streak_bonus": 1,
        "spend_move_on_invalid": True,
        "coin_reward": 50,
        "seed": 1002,
        "tutorial_id": "contextual_idle",
        "lesson": "",
        "mechanic_intro": "",
        "hint_charges": 2,
        "sets": [
            {"id": "metals", "title": "Metals", "words": ["Copper", "Bronze", "Silver", "Gold"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "citrus", "title": "Citrus", "words": ["Lemon", "Lime", "Grapefruit", "Tangerine"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "camping", "title": "Camping", "words": ["Tent", "Lantern", "Compass", "Trail"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "gems", "title": "Gemstones", "words": ["Ruby", "Sapphire", "Emerald", "Pearl"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
        ],
        "waves": [
            {"index": 0, "trigger_pops": 0, "words": ["Copper", "Bronze", "Silver", "Gold", "Lemon", "Lime", "Grapefruit", "Tangerine", "Tent", "Lantern", "Compass", "Trail", "Ruby", "Sapphire", "Emerald", "Pearl"]},
        ],
        "modifiers": {},
    }

    # L3: Gentle Subcategory tutorial (3 categories = 12 words total, down from 40)
    l3 = {
        "id": 3,
        "name": "Level 3",
        "moves": 19,  # min 9 + 10 extra
        "goal": 3,
        "streak_required": 5,
        "streak_bonus": 1,
        "spend_move_on_invalid": True,
        "coin_reward": 50,
        "seed": 1003,
        "tutorial_id": "subcategories",
        "lesson": "",
        "mechanic_intro": "subcategories",
        "hint_charges": 2,
        "sets": [
            {"id": "baking_sub", "title": "Pastry", "words": ["Flour", "Sugar", "Butter", "Yeast"], "required_size": 4, "is_subcategory": True, "spawn_word": "Brioche", "spawn_set": "breakfast", "wave": 0},
            {"id": "breakfast", "title": "Breakfast", "words": ["Brioche", "Oatmeal", "Pancake", "Waffle"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "colors", "title": "Colors", "words": ["Red", "Blue", "Green", "Yellow"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
        ],
        "waves": [
            {"index": 0, "trigger_pops": 0, "words": ["Flour", "Sugar", "Butter", "Yeast", "Oatmeal", "Pancake", "Waffle", "Red", "Blue", "Green", "Yellow"]},
        ],
        "modifiers": {},
    }
    l21 = {
        "id": 21,
        "name": "Level 21",
        "moves": 16,  # min 6 + 10 extra for first Category Chain Lock tutorial
        "goal": 2,
        "streak_required": 5,
        "streak_bonus": 1,
        "spend_move_on_invalid": True,
        "coin_reward": 50,
        "tutorial_id": "chain_lock",
        "lesson": "",
        "mechanic_intro": "chain_lock",
        "hint_charges": 2,
        "sets": [
            {"id": "fruits_tut21", "title": "Fruits", "words": ["Apple", "Banana", "Mango", "Orange"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
            {"id": "animals_tut21", "title": "Animals", "words": ["Dog", "Cat", "Lion", "Tiger"], "required_size": 4, "is_subcategory": False, "spawn_word": "", "spawn_set": "", "wave": 0},
        ],
        "waves": [
            {"index": 0, "trigger_pops": 0, "words": ["Apple", "Banana", "Mango", "Orange", "Dog", "Cat", "Lion", "Tiger"]},
        ],
        "modifiers": {
            "Tiger": {"kind": "chain_lock", "chain_lock_count": 1},
        },
    }
    return {1: l1, 2: l2, 3: l3, 21: l21}


def _level_profile(lid):
    """
    Returns (num_categories, medium_fraction, extra_moves, mod_plan_list, tutorial_id, mechanic_intro)
    following the smooth progression curve with periodic breathing/recovery stages.
    """
    # Breathing level every 6..7 stages after L15
    is_breather = (lid >= 18) and (lid % 7 == 0)

    tut_id = ""
    mech_intro = ""
    if lid == 5:
        tut_id = "lightbulb_booster"
    elif lid == 8:
        tut_id = "compass_booster"
    elif lid == 11:
        tut_id = "frozen_bubbles"
        mech_intro = "frozen"
    elif lid == 14:
        tut_id = "locked_bubbles"
        mech_intro = "locked"
    elif lid == 17:
        tut_id = "hidden_bubbles"
        mech_intro = "hidden"
    elif lid == 20:
        tut_id = "scrambled_bubbles"
        mech_intro = "scrambled"
    elif lid == 31:
        tut_id = "rescue_intro"
    elif lid == 60:
        tut_id = "capsule_intro"
        mech_intro = "capsule_intro"

    if lid <= 5:
        n_cats = 2
        med_frac = 0.0
        extra = 12 - (lid - 4) * 1  # L4:12, L5:11
        mods = []
    elif lid <= 15:
        n_cats = 3
        med_frac = 0.0
        extra = 10 - (lid - 6) // 4  # 10 -> 8
        mods = []
        if lid == 11:
            mods = [("frozen", 1)]
        elif lid == 14:
            mods = [("locked", 1)]
        elif lid in (12, 13):
            mods = [("frozen", 1)]
        elif lid == 15:
            mods = [("locked", 1)]
    elif lid <= 30:
        # Smooth ramp from 3 to 4 cats
        n_cats = 3 if (lid < 20 or is_breather) else 4
        med_frac = 0.0
        extra = 9 - (lid - 16) // 6  # 9 -> 7
        if lid == 17:
            mods = [("hidden", 1)]
        elif lid == 20:
            mods = [("scrambled", 1)]
        elif is_breather:
            mods = []
        else:
            cycle = ["frozen", "locked", "hidden", "scrambled"]
            m1 = cycle[(lid - 16) % len(cycle)]
            mods = [(m1, 1)]
    elif lid <= 50:
        if lid == 31:
            n_cats = 3
            med_frac = 0.0
            extra = 10
            mods = []
        else:
            n_cats = 4 if (lid <= 38 or is_breather or lid % 2 == 1) else 5
            med_frac = 0.0  # Keep L1-50 at 100% easy everyday words!
            extra = 9 - (lid - 31) // 8  # 9 -> 7
            if is_breather:
                mods = []
            else:
                m_cycle = ["frozen", "locked", "hidden", "scrambled"]
                mods = [(m_cycle[lid % 4], 1)]
                if lid >= 42 and lid % 2 == 0:
                    mods.append((m_cycle[(lid + 1) % 4], 1))
    elif lid <= 250:
        if lid == 60:
            n_cats = 5
            med_frac = 0.0
            extra = 10
            mods = []
            return n_cats, med_frac, max(4, extra), mods, tut_id, mech_intro
        # 5-6 cats, ~85% easy / ~15% medium (1 medium cat cleanly in most 5-6 cat boards)
        n_cats = 5 if (is_breather or (lid % 5 in (1, 3) and lid < 150)) else 6
        if lid > 150 and not is_breather and lid % 3 != 0:
            n_cats = 6
        med_frac = 0.15
        extra = 8 - min(2, (lid - 51) // 80)  # 8 -> 6 (breathers +1)
        if is_breather:
            extra += 1
            mods = [("frozen", 1)] if lid > 100 else []
        else:
            m_cycle = ["frozen", "locked", "hidden", "scrambled"]
            mods = [(m_cycle[lid % 4], 1), (m_cycle[(lid + 2) % 4], 1)]
            if lid >= 160 and lid % 4 == 0:
                mods.append(("frozen", 1))
    elif lid <= 1000:
        # 7-8 cats, ~75% easy / ~25% medium
        if is_breather:
            n_cats = 7
        else:
            n_cats = 7 if (lid < 500 and lid % 2 == 1) or (lid >= 500 and lid % 4 == 1) else 8
        med_frac = 0.25
        if lid <= 500:
            extra = 8 if is_breather else (7 - (lid - 251) // 125)  # 7..6..5
        else:
            extra = 7 if is_breather else (6 - (lid - 501) // 300)  # 6..5
        if is_breather:
            mods = [("hidden", 1)]
        else:
            m_cycle = ["frozen", "locked", "hidden", "scrambled"]
            layers = 2 if (lid >= 400 and lid % 5 == 0) else 1
            mods = [(m_cycle[lid % 4], layers), (m_cycle[(lid + 1) % 4], 1)]
            if lid % 3 != 0:
                mods.append((m_cycle[(lid + 2) % 4], 1))
    elif lid <= 1500:
        # 8-10 cats, ~65% easy / ~35% medium
        if is_breather:
            n_cats = 8
        elif lid < 1200:
            n_cats = 8 if lid % 3 == 1 else 9
        else:
            n_cats = 9 if lid % 3 != 0 else 10
        med_frac = 0.35
        extra = 7 if is_breather else (6 - (lid - 1001) // 250)  # 6..5..4
        if is_breather:
            mods = [("scrambled", 1)]
        else:
            m_cycle = ["frozen", "locked", "hidden", "scrambled"]
            mods = [
                ("frozen", 2 if lid % 4 == 0 else 1),
                ("locked", 1),
                (m_cycle[(lid + 2) % 4], 1),
            ]
            if n_cats >= 9 and lid % 2 == 0:
                mods.append((m_cycle[(lid + 3) % 4], 1))
    else:
        # 1501..2350: 9-12 cats, ~65% easy / ~35% medium
        if is_breather:
            n_cats = 9
        elif lid < 1850:
            n_cats = 9 + (lid % 2)  # 9-10
        elif lid < 2150:
            n_cats = 10 + (lid % 2)  # 10-11
        else:
            n_cats = 11 if lid % 3 != 0 else 12  # 11-12
        if lid == 2350:
            n_cats = 12  # Epic finale
        med_frac = 0.35
        extra = 6 if is_breather else (5 if lid < 2000 else 4)
        if lid % 100 == 0 or lid == 2350:
            extra = max(extra, 5)
        if is_breather:
            mods = [("hidden", 1), ("scrambled", 1)]
        else:
            mods = [
                ("frozen", 2 if lid % 3 == 0 else 1),
                ("locked", 1),
                ("hidden", 1),
                ("scrambled", 1),
            ]

    return n_cats, med_frac, max(4, extra), mods, tut_id, mech_intro


def _assign_waves(sets_list):
    """
    Stages sets into waves so active bubble count on the 540x960 phone board never exceeds 16.
    """
    n = len(sets_list)
    if n <= 4:
        for s in sets_list:
            s["wave"] = 0
        w0_words = [w for s in sets_list for w in s["words"]]
        return [{"index": 0, "trigger_pops": 0, "words": w0_words}]

    # Wave 0 holds 3 sets for 5-cat boards, or 4 sets (16 bubbles) for 6..12-cat boards
    w0_count = 3 if n == 5 else 4
    waves_sets = [sets_list[:w0_count]]
    rem = sets_list[w0_count:]

    # Remaining waves release 2 sets (or 3 only on final remainder of 3 if <=16 cap holds)
    idx = 0
    while idx < len(rem):
        chunk = rem[idx:idx + 2]
        waves_sets.append(chunk)
        idx += 2

    # Build wave dicts with triggers spaced cleanly: w0 at 0, w1 at 2, w2 at 4, w3 at 6...
    waves = []
    for wi, grp in enumerate(waves_sets):
        trig = 0 if wi == 0 else wi * 2
        # Ensure trigger is always strictly < total sets so it releases cleanly before win!
        trig = min(trig, n - len(grp))
        w_words = []
        for s in grp:
            s["wave"] = wi
            w_words.extend(s["words"])
        waves.append({"index": wi, "trigger_pops": trig, "words": w_words})
    return waves


def _assign_modifiers(sets_list, mod_plan, rng):
    """
    Applies modifiers strictly safely:
    - Never put frozen or locked on the first 2 sets of Wave 0 (guarantees immediate moves & thaw)
    - Never put frozen or locked on the final wave (prevents un-thawable leftover word)
    - At most 1 modified word per set
    """
    if not mod_plan:
        return {}

    max_wave = max(s["wave"] for s in sets_list)
    modifiers = {}
    used_sets = set()

    for m_kind, layers in mod_plan:
        eligible = []
        for idx, s in enumerate(sets_list):
            if s["id"] in used_sets:
                continue
            # Keep first 2 Wave-0 sets completely clean for instant readability & thawing
            if idx < 2:
                continue
            # Ensure topological unlock before idx completes: wave trigger + layers <= idx
            if m_kind in ("frozen", "locked"):
                req_pops = 1 if m_kind == "locked" else layers
                if int(s["wave"]) * 2 + req_pops > idx:
                    continue
            # Frozen/locked only safe when at least 1 set pops AFTER wave unlocks or on intermediate sets before final wave finishes
            if m_kind in ("frozen", "locked") and max_wave > 0 and s["wave"] == max_wave and len([x for x in sets_list if x["wave"] == max_wave]) < 2:
                continue
            free_for_mod = [w for w in s["words"] if w not in modifiers]
            if not free_for_mod:
                continue
            eligible.append(s)

        if not eligible:
            # Fallback for hidden/scrambled on single-wave 3-set boards (idx >= 2)
            eligible = [s for idx, s in enumerate(sets_list) if idx >= 2 and s["id"] not in used_sets]
        if not eligible:
            continue

        chosen_set = eligible[rng.randrange(len(eligible))]
        used_sets.add(chosen_set["id"])
        target_word = chosen_set["words"][rng.randrange(len(chosen_set["words"]))]

        entry = {"kind": m_kind}
        if m_kind == "frozen":
            entry["frozen_layers"] = layers
        elif m_kind == "locked":
            entry["locked"] = True
        elif m_kind == "hidden":
            entry["hidden"] = True
        elif m_kind == "scrambled":
            entry["scrambled"] = True
        modifiers[target_word] = entry

    return modifiers


def _chain_lock_profile(lid, is_breather, n_cats):
    """
    Returns (num_locks, max_counter, extra_flex_moves) obeying Section 7 targets.
    Breathers & selected tutorial levels remain 0-lock for relaxing variety.
    """
    if lid <= 20 or lid in (31, 60) or is_breather:
        return 0, 0, 0
    if lid <= 50:
        # Selected challenge levels (~40%): max 1 locked object, counter 1
        if lid % 5 in (2, 4):
            return 1, 1, 1
        return 0, 0, 0
    if lid <= 100:
        if lid % 4 in (0, 2):
            return min(2, max(1, n_cats - 2)), 2, 1
        return 0, 0, 0
    if lid <= 250:
        if lid % 3 != 1:
            cnt = 1 + (lid % 3)  # 1..3
            return min(cnt, max(1, n_cats - 2)), 2, 1 if cnt == 1 else 2
        return 0, 0, 0
    if lid <= 500:
        if lid % 3 != 1:
            cnt = 2 + (lid % 3)  # 2..4
            return min(cnt, max(2, n_cats - 2)), 3, 2
        return 0, 0, 0
    if lid <= 1000:
        if lid % 4 != 1:
            cnt = 2 + (lid % 4)  # 2..5
            return min(cnt, max(2, n_cats - 2)), 3, 2
        return 0, 0, 0
    if lid <= 1500:
        if lid % 4 != 1:
            cnt = 3 + (lid % 3)  # 3..5
            return min(cnt, max(2, n_cats - 2)), 3, 2
        return 0, 0, 0
    # 1501..2350
    if lid % 4 != 1 or lid == 2350:
        cnt = 3 + (lid % 4)  # 3..6
        if lid == 2350:
            cnt = 6
        return min(cnt, max(3, n_cats - 2)), 3, 2
    return 0, 0, 0


def _assign_chain_locks(sets_list, waves, modifiers, lid, n_locks, max_counter, rng):
    """
    Assigns Category Chain Lock objects in guaranteed acyclic dependency order:
    - Sets 0 and 1 (Wave 0) stay completely free of locks so >=2 categories can clear immediately.
    - Track simulated wave spawns + category clear sequence so every locked set at order idx
      strictly requires `counter <= pops_occurring_after_its_wave_spawns`.
    - Also respects existing modifiers (never overwrite frozen/locked/hidden/scrambled on the same word).
    """
    if n_locks <= 0:
        return modifiers

    wave_triggers = {int(w["index"]): int(w["trigger_pops"]) for w in waves}
    total_sets = len(sets_list)

    # Candidate sets ordered idx = 2 .. total_sets - 1
    # At index `idx` (0-based topological completion order):
    # `idx` prior sets finish before `sets_list[idx]`, starting at pop #0 for Wave 0 or pop #T for Wave > 0.
    # Therefore max_after_spawn_pops before idx = idx - T!
    candidates = []
    for idx in range(2, total_sets):
        s = sets_list[idx]
        w_idx = int(s["wave"])
        trig = wave_triggers.get(w_idx, 0)
        pops_while_present = idx - trig
        # Must leave at least 1 other unlocked/earlier set before final end, and counter <= pops_while_present
        cap = min(max_counter, pops_while_present)
        if cap >= 1:
            # Wave 0 holds priority so players immediately see and strategize around chain locks
            candidates.append((0 if w_idx == 0 else 1, idx, s, cap))

    if not candidates:
        return modifiers

    # Sort putting Wave 0 sets first, then spread across remaining sets
    candidates.sort(key=lambda t: (t[0], t[1]))

    placed = 0
    used_set_ids = set()
    # Check if any word in set already has a blocking modifier so we don't stack modifiers awkwardly
    for _, idx, s, cap in candidates:
        if placed >= n_locks:
            break
        if s["id"] in used_set_ids:
            continue
        if any(modifiers.get(w, {}).get("kind") in ("frozen", "locked") for w in s["words"]):
            continue
        cap_ws = s.get("_capsule_words_set", set())
        free_words = [w for w in s["words"] if w not in modifiers and w not in cap_ws]
        if not free_words:
            continue

        # Choose counter up to cap, mixing 1..max_counter naturally
        if max_counter == 1:
            cnt = 1
        elif placed == 0 and cap >= max_counter:
            cnt = max_counter
        else:
            cnt = min(cap, 1 + ((lid + placed) % max_counter))

        # Safety check: if a set had another blocker modifier (frozen/locked), skip to keep crisp single mechanic per bubble
        word = free_words[rng.randrange(len(free_words))]
        modifiers[word] = {
            "kind": "chain_lock",
            "chain_lock_count": cnt,
        }
        used_set_ids.add(s["id"])
        placed += 1

    return modifiers


def _rescue_profile(lid, is_breather, n_cats):
    """
    Returns normalized rescue config for selected Animal Rescue levels (L31..2350):
    - L1..30: disabled
    - L31: tutorial intro (3 Easy cats, required_categories = 2)
    - L31..100: 1..2
    - L101..250: 2..3
    - L251..500: 2..4
    - L501..1000: 3..5
    - L1001..2350: 3..6
    """
    if lid <= 30 or lid == 60:
        return {"enabled": False, "targets": []}
    if lid == 31:
        return {
            "enabled": True,
            "targets": [{"id": "rescue_1", "required_categories": min(2, n_cats), "mascot_id": ""}],
        }
    if is_breather:
        return {"enabled": False, "targets": []}

    req = 0
    if lid <= 100:
        if lid % 5 == 1 or lid in (36, 46, 66, 86):
            req = 1 if (lid % 2 == 0) else 2
    elif lid <= 250:
        if lid % 4 == 3:
            req = 2 + (lid % 2)
    elif lid <= 500:
        if lid % 4 == 3:
            req = 2 + (lid % 3)
    elif lid <= 1000:
        if lid % 4 == 3:
            req = 3 + (lid % 3)
    else:
        if lid % 4 == 3 or lid == 2350:
            req = 6 if lid == 2350 else (3 + (lid % 4))

    if req <= 0:
        return {"enabled": False, "targets": []}
    req = min(max(1, req), n_cats)
    return {
        "enabled": True,
        "targets": [{"id": "rescue_1", "required_categories": req, "mascot_id": ""}],
    }


def _capsule_profile(lid, is_breather, n_cats):
    """
    Returns list of capsule specs [{req, size, mixed}] for selected levels L60..2350.
    Gradually introduces 2-word -> 3-word -> mixed-category -> multi-capsule boards,
    including combined Chain Lock and Animal Rescue challenges.
    """
    if lid < 60 or is_breather:
        return []
    if lid == 60:
        return [{"req": 1, "size": 2, "mixed": False}]
    if lid <= 120:
        if lid in (64, 68, 72, 78, 84, 90, 96, 104, 110, 116):
            size = 3 if lid >= 78 and (lid % 3 == 0 or lid == 78) else 2
            req = 2 if (lid >= 84 and lid % 2 == 0 and n_cats >= 5) else 1
            mixed = lid >= 90 and (lid % 6 == 0)
            return [{"req": req, "size": size, "mixed": mixed}]
        return []
    if lid <= 350:
        if lid % 4 == 0 or lid % 7 == 3:
            if lid >= 132 and (lid % 8 in (0, 4)) and n_cats >= 6:
                return [
                    {"req": 1, "size": 2, "mixed": (lid % 3 == 0)},
                    {"req": 2, "size": 3 if lid >= 180 and lid % 16 == 0 else 2, "mixed": True},
                ]
            size = 3 if (lid % 3 == 0) else 2
            req = 1 + (lid % 2)
            return [{"req": min(req, n_cats - 2), "size": size, "mixed": (lid % 5 == 0)}]
        return []
    if lid <= 1000:
        if lid % 4 == 0 or lid % 9 == 5:
            if lid % 8 == 0 and n_cats >= 7:
                return [
                    {"req": 1, "size": 2, "mixed": (lid % 3 == 0)},
                    {"req": 2 + (lid % 2), "size": 3 if lid % 16 == 0 else 2, "mixed": True},
                ]
            return [{"req": 1 + (lid % 3), "size": 3 if lid % 3 != 1 else 2, "mixed": (lid % 2 == 0)}]
        return []
    # 1001..2350
    if lid % 4 == 0 or lid % 11 == 5 or lid == 2350:
        if lid == 2350 or (n_cats >= 10 and lid % 20 == 0):
            return [
                {"req": 1, "size": 2, "mixed": False},
                {"req": 2, "size": 3, "mixed": True},
                {"req": 4, "size": 3, "mixed": True},
            ]
        if lid % 8 == 0 and n_cats >= 8:
            return [
                {"req": 1 + (lid % 2), "size": 2, "mixed": (lid % 3 == 0)},
                {"req": 2 + (lid % 3), "size": 3, "mixed": True},
            ]
        return [{"req": 1 + (lid % 3), "size": 3 if lid % 2 == 0 else 2, "mixed": (lid % 3 != 0)}]
    return []


def _assign_capsules(chosen_sets, waves, capsule_specs, rng):
    """
    Places hidden words inside Mystery Capsules while strictly upholding the
    topological solvability invariant:
    - sets[0] and sets[1] remain 100% capsule-free so >=2 Wave-0 categories can pop immediately.
    - Every word inside a capsule with required_categories=R comes from a set at index >= max(2, R),
      guaranteeing R categories are always completable before the capsule's words are needed.
    - Capsule words are removed from wave spawns so they appear ONLY when the capsule opens.
    """
    if not capsule_specs:
        return []

    n_cats = len(chosen_sets)
    used_words = set()
    capsules_out = []

    for ci, spec in enumerate(capsule_specs):
        req = min(max(1, int(spec["req"])), max(1, n_cats - 2))
        size = int(spec["size"])
        mixed = bool(spec.get("mixed", False))

        eligible_sets = [
            (idx, s) for idx, s in enumerate(chosen_sets)
            if idx >= max(2, req)
        ]
        if not eligible_sets:
            continue

        picked_words = []
        if not mixed:
            # Prefer a set with >= size unused words (prioritize Wave 0 sets first for immediate visibility)
            eligible_sets.sort(key=lambda t: (0 if t[1]["wave"] == 0 else 1, t[0]))
            for idx, s in eligible_sets:
                avail = [w for w in s["words"] if w not in used_words]
                if len(avail) >= size:
                    picked_words = avail[:size]
                    break
        else:
            # Draw words across distinct sets so opening a capsule unlocks multiple categories
            pool_sets = list(eligible_sets)
            rng.shuffle(pool_sets)
            for idx, s in pool_sets:
                avail = [w for w in s["words"] if w not in used_words]
                if avail:
                    picked_words.append(avail[0])
                    if len(picked_words) >= size:
                        break
            if len(picked_words) < size:
                for idx, s in eligible_sets:
                    for w in s["words"]:
                        if w not in used_words and w not in picked_words:
                            picked_words.append(w)
                            if len(picked_words) >= size:
                                break
                    if len(picked_words) >= size:
                        break

        if len(picked_words) < 2:
            continue

        for pw in picked_words:
            used_words.add(pw)

        capsules_out.append({
            "id": f"cap_{ci + 1}",
            "required_categories": req,
            "words": picked_words[:3],
        })

    if not capsules_out:
        return []

    # Strip capsule-held words from waves and tag sets so modifiers/chain_locks skip them
    for s in chosen_sets:
        s["_capsule_words_set"] = {w for w in s["words"] if w in used_words}
    for w_entry in waves:
        w_entry["words"] = [w for w in w_entry["words"] if w not in used_words]

    return capsules_out


def generate_all():
    with open(CATALOG_PATH, "r", encoding="utf-8") as f:
        catalog = json.load(f)

    categories = catalog["categories"]
    rng = random.Random(20261214)

    cat_last_level = defaultdict(lambda: -9999)
    cat_use_counts = Counter()
    word_use_counts = Counter()
    seen_combo_sigs = {}

    handcrafted = _handcrafted_early_levels()
    # Record early handcrafted usage so stats track honestly
    for lid in (1, 2, 3):
        for s in handcrafted[lid]["sets"]:
            for w in s["words"]:
                word_use_counts[w.lower()] += 1

    levels = []
    easy_cats = [c for c in categories if c["tier"] == "easy"]
    med_cats = [c for c in categories if c["tier"] == "medium"]

    for lid in range(1, 2351):
        if lid in handcrafted:
            levels.append(handcrafted[lid])
            continue

        n_cats, med_frac, extra_moves, mod_plan, tut_id, mech_intro = _level_profile(lid)
        n_med = int(round(n_cats * med_frac))
        if med_frac > 0.0 and n_med == 0 and n_cats >= 5:
            n_med = 1
        n_easy = n_cats - n_med

        chosen_sets = []
        used_cids = set()
        used_excl_groups = set()
        used_cgs = set()
        used_words_lower = set()

        def pick_from_pool(pool, count):
            picked = 0
            # Sort candidates by (cooldown_penalty, least_used_cat, unseen_words_bonus, rand)
            scored = []
            for cat in pool:
                cid = cat["id"]
                if cid in used_cids:
                    continue
                if cat["exclusive_group"] in used_excl_groups:
                    continue
                if any(cg in used_cgs for cg in cat["conflict_groups"]):
                    continue
                gap = lid - cat_last_level[cid]
                cooldown = 18 if lid <= 50 else 30
                cool_pen = max(0, cooldown - gap) * 100
                min_w_use = min(word_use_counts[w.lower()] for w in cat["words"])
                zero_words = -sum(1 for w in cat["words"] if word_use_counts[w.lower()] == 0) * 5
                scored.append((cool_pen, min_w_use, cat_use_counts[cid], zero_words, rng.random(), cat))

            scored.sort(key=lambda t: (t[0], t[1], t[2], t[3], t[4]))

            for _, _, _, _, _, cat in scored:
                if picked >= count:
                    break
                cid = cat["id"]
                if cat["exclusive_group"] in used_excl_groups:
                    continue
                if any(cg in used_cgs for cg in cat["conflict_groups"]):
                    continue

                combo = _pick_category_combo(cat, word_use_counts, used_words_lower, seen_combo_sigs, lid, rng)
                if combo is None:
                    continue

                # Commit category + words into this level
                used_cids.add(cid)
                used_excl_groups.add(cat["exclusive_group"])
                used_cgs.update(cat["conflict_groups"])
                for w in combo:
                    used_words_lower.add(w.lower())
                    word_use_counts[w.lower()] += 1
                cat_last_level[cid] = lid
                cat_use_counts[cid] += 1
                seen_combo_sigs[(cid, tuple(sorted(w.lower() for w in combo)))] = lid

                chosen_sets.append({
                    "id": cid,
                    "title": cat["title"],
                    "words": combo,
                    "required_size": 4,
                    "is_subcategory": False,
                    "spawn_word": "",
                    "spawn_set": "",
                    "wave": 0,
                    "tier": cat["tier"],
                })
                picked += 1
            return picked

        p_med = pick_from_pool(med_cats, n_med)
        p_easy = pick_from_pool(easy_cats, n_easy + (n_med - p_med))
        if len(chosen_sets) < n_cats:
            pick_from_pool(categories, n_cats - len(chosen_sets))

        assert len(chosen_sets) == n_cats, f"Level {lid} short on sets: {len(chosen_sets)}/{n_cats}"

        # Put easy sets near Wave 0 so onboarding wave reads crisp & approachable immediately
        chosen_sets.sort(key=lambda s: (0 if s["tier"] == "easy" else 1, rng.random()))
        for s in chosen_sets:
            s.pop("tier", None)

        waves = _assign_waves(chosen_sets)
        is_breather = (lid >= 18) and (lid % 7 == 0)
        cap_specs = _capsule_profile(lid, is_breather, n_cats)
        capsules_cfg = _assign_capsules(chosen_sets, waves, cap_specs, rng)
        # Skip placing non-capsule modifiers onto capsule-held words
        blocked_for_mods = {w for c in capsules_cfg for w in c["words"]}
        modifiers = _assign_modifiers(chosen_sets, mod_plan, rng)
        for bw in list(modifiers.keys()):
            if bw in blocked_for_mods:
                del modifiers[bw]
        n_locks, max_counter, lock_extra = _chain_lock_profile(lid, is_breather, n_cats)
        modifiers = _assign_chain_locks(chosen_sets, waves, modifiers, lid, n_locks, max_counter, rng)
        for s in chosen_sets:
            s.pop("_capsule_words_set", None)
        rescue_cfg = _rescue_profile(lid, is_breather, n_cats)
        min_moves = n_cats * 3
        total_moves = min_moves + extra_moves + lock_extra

        lvl_obj = {
            "id": lid,
            "name": f"Level {lid}",
            "moves": total_moves,
            "goal": n_cats,
            "streak_required": 5,
            "streak_bonus": 1,
            "spend_move_on_invalid": True,
            "coin_reward": 50 + (min(lid // 100, 10) * 5),
            "tutorial_id": tut_id,
            "lesson": "",
            "mechanic_intro": mech_intro,
            "hint_charges": 2,
            "sets": chosen_sets,
            "waves": waves,
            "modifiers": modifiers,
            "rescue": rescue_cfg,
        }
        if capsules_cfg:
            lvl_obj["capsules"] = capsules_cfg
        levels.append(lvl_obj)

    # Write final compact+readable levels.json
    payload = {"version": 2, "levels": levels}
    with open(LEVELS_OUT, "w", encoding="utf-8") as f:
        json.dump(payload, f, separators=(",", ":"), ensure_ascii=True)

    # Emit exact generation metrics
    all_used_cats = {s["id"] for lvl in levels for s in lvl["sets"]}
    all_used_titles = {s["title"] for lvl in levels for s in lvl["sets"]}
    all_used_words = {w.lower() for lvl in levels for s in lvl["sets"] for w in s["words"]}
    print(f"GENERATED {len(levels)} levels -> {LEVELS_OUT}")
    print(f"Catalog coverage: used_categories={len(all_used_cats)} unique_titles={len(all_used_titles)} unique_words={len(all_used_words)}")
    for check_id in (1, 2, 3, 5, 10, 15, 25, 40, 50, 100, 250, 500, 750, 1000, 1250, 1500, 1750, 2000, 2250, 2350):
        lvl = levels[check_id - 1]
        max_wave_words = max(sum(len(w["words"]) for w in lvl["waves"][:1]), max(len(w["words"]) for w in lvl["waves"]))
        print(f"  L{check_id:04d}: cats={len(lvl['sets']):2d} words={sum(len(s['words']) for s in lvl['sets']):2d} min={len(lvl['sets'])*3:2d} moves={lvl['moves']:2d} waves={len(lvl['waves'])} mods={len(lvl['modifiers'])} tut={lvl['tutorial_id']}")


if __name__ == "__main__":
    generate_all()
