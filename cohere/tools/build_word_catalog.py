#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Compiles the curated Merge Bubbles category & everyday-English word database from
catalog_part1..catalog_part5 into cohere/data/levels/category_word_catalog.json,
attaching conflict groups and running strict quality validation.
"""

import json
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)

from catalog_part1 import CATEGORIES_PART1
from catalog_part2 import CATEGORIES_PART2
from catalog_part3 import CATEGORIES_PART3
from catalog_part4 import CATEGORIES_PART4
from catalog_part5 import CATEGORIES_PART5

CATALOG_OUT = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "data", "levels", "category_word_catalog.json"))

# Semantic ambiguity conflict groups: any two categories touching the same semantic risk
# are forbidden from co-occurring in the same level (even if they use different 4-word subsets).
SEMANTIC_CONFLICTS = {
    "cg_fruit_color": {
        "fruits_everyday", "citrus_bar", "berries_basket", "tropical_fruits", "melons_summer",
        "stone_fruits", "dried_fruits", "fruit_salad", "pie_fillings", "fruit_juices",
        "colors_core", "warm_shades", "cool_shades", "pastel_shades", "neutral_tones", "rainbow_colors",
        "flowers_garden", "meadow_flowers", "spring_flowers", "gemstones", "metals_list",
    },
    "cg_animals_vs_food": {
        "farm_animals", "water_birds", "flightless_birds", "ocean_fish", "shellfish_sea",
        "freshwater_fish", "seafood_plate", "deli_meats", "bbq_cookout", "roast_dinner",
        "thanksgiving_feast", "pet_fish", "coral_reef",
    },
    "cg_bat_ball": {"night_animals", "caves_caverns", "baseball_game"},
    "cg_mouse_pc": {"rodents_burrow", "technology_core", "computer_parts", "gaming_setup"},
    "cg_spring_season": {"seasons_yearly", "easter_spring", "spring_time", "spring_flowers", "waterfalls_lakes", "temperature_words", "weather_adjectives", "weather_daily", "weather_feelings", "summer_vibes", "autumn_harvest", "autumn_nature", "winter_scene", "winter_holidays"},
    "cg_daytime_cycle": {"times_of_day", "sunset_sky", "morning_alarm", "morning_routine", "night_routine", "bedtime_routine", "sky_daytime", "night_sky_view"},
    "cg_meals_overlap": {"fast_food", "kids_menu", "frozen_aisle", "dairy_aisle", "pancake_house", "seafood_plate", "bbq_cookout", "roast_dinner", "appetizers", "movie_snacks", "grocery_aisles"},
    "cg_turkey": {"flightless_birds", "deli_meats", "thanksgiving_feast"},
    "cg_mint_herb": {"fresh_herbs", "tea_herbs", "pastel_shades", "candy_aisle"},
    "cg_cherry_apple": {"fruits_everyday", "stone_fruits", "spring_flowers", "pie_fillings", "pies_flavors"},
    "cg_chocolate": {"chocolate_bar", "milkshakes", "easter_spring", "valentine_day", "bakery_ingredients2"},
    "cg_coffee_drinks": {"drinks_everyday", "hot_drinks", "coffee_menu", "coffee_extras", "coffee_maker", "morning_drinks", "tea_shop", "tea_time_snacks"},
    "cg_bread_baking": {"breakfast_classic", "bakery_items", "bread_types", "bakery_counters", "baking_ingredients", "baking_ingredients2", "baking_tools", "bakery_smells"},
    "cg_tools_build": {"tools_workshop", "garden_shed", "carpentry_wood", "building_verbs", "garage_items", "hardware_bits"},
    "cg_art_paint": {"art_materials", "painting_studio", "painting_home", "art_actions", "drawing_class", "crafts_hobby", "craft_paper"},
    "cg_clothes_wear": {"everyday_clothes", "tops_shirts", "pants_bottoms", "winter_clothing", "summer_clothing", "winter_clothes2", "gloves_mittens", "laundry_sorting", "sleepwear_night", "formal_attire", "swimwear_gear"},
    "cg_shoes": {"footwear_shoes", "shoe_types", "shoe_care", "winter_clothing", "winter_clothes2", "rainy_day", "rain_gear", "track_gear"},
    "cg_sports_gear": {"sports_popular", "ball_sports", "soccer_game", "baseball_game", "basketball_game", "tennis_match", "football_game", "hockey_rink", "water_sports", "winter_sports", "ski_resort", "swimming_pool", "water_park"},
    "cg_camera_photo": {"photography_kit", "camera_settings", "phone_apps", "tech_devices", "photo_album"},
    "cg_music_sound": {"instruments_all", "string_inst", "wind_brass", "percussion_band", "rock_band", "orchestra_hall", "piano_class", "music_terms", "music_reading", "music_actions", "music_app"},
    "cg_winter_ice": {"winter_scene", "winter_clothing", "winter_clothes2", "winter_sports", "winter_holidays", "winter_cozy", "ski_resort", "glaciers_ice", "arctic_wildlife", "christmas_eve"},
    "cg_beach_ocean": {"beach_coast", "beach_resort", "ocean_features", "island_life", "tropical_resort", "sea_animals", "shellfish_sea", "coral_reef", "beach_animals", "water_sports"},
    "cg_camping_out": {"camping_outdoors", "camping_trip", "camping_safety", "camping_food", "camping_night", "summer_camp", "hiking_trail", "rock_climbing"},
    "cg_home_rooms": {"house_rooms", "bedroom_items", "living_room", "kitchen_utensils", "bathroom_items", "bath_shower", "laundry_day", "closet_items", "attic_treasures", "porch_patio"},
    "cg_sleep_night": {"sleepwear_night", "bedtime_routine", "night_routine", "sleep_words", "night_sky_view", "night_animals"},
    "cg_post_mail": {"mail_shipping", "post_office", "post_box", "office_desk", "email_inbox"},
    "cg_space_sky": {"night_sky_view", "sky_daytime", "planets_solar", "outer_space", "moon_phases", "space_rocks", "space_shuttle", "space_astronaut", "camping_night"},
    "cg_math_shapes": {"math_basics", "math_advanced", "shapes_2d", "shapes_3d", "geometry_lines", "shapes_flat", "geometry_terms", "shape_describe"},
    "cg_magic_fairytale": {"royalty_castle", "castle_kingdom", "royal_court", "castle_parts", "magic_fairytale", "magic_show", "greek_myths"},
    "cg_holiday_party": {"birthday_party", "birthday_fun", "party_decor", "party_games", "holidays_list", "calendar_events", "new_year_eve"},
    "cg_emotions_traits": {"emotions_core", "emotions_basic", "happy_moods", "calm_moods", "positive_traits", "good_traits", "feel_adjectives", "positive_actions"},
    "cg_dogs_pets": {"pets_home", "pets_everyday", "dogs_breeds", "dog_breeds", "working_dogs", "small_dogs", "dog_world", "pet_supplies", "cat_breeds", "cat_behavior"},
    "cg_geo_world": {"continents_list", "countries_popular", "more_countries", "europe_countries", "asia_countries", "americas_nations", "world_cities", "us_cities", "world_oceans", "famous_rivers", "landmarks", "natural_wonders"},
}


def build_catalog():
    all_raw = CATEGORIES_PART1 + CATEGORIES_PART2 + CATEGORIES_PART3 + CATEGORIES_PART4 + CATEGORIES_PART5

    cat_conflicts = {}
    for cg_name, members in SEMANTIC_CONFLICTS.items():
        for cid in members:
            cat_conflicts.setdefault(cid, []).append(cg_name)

    categories = []
    seen_ids = set()
    seen_titles = set()
    all_unique_words = set()
    easy_words = set()
    medium_words = set()

    for cid, title, domain, excl_group, tier, words in all_raw:
        assert cid not in seen_ids, f"Duplicate category id: {cid}"
        assert title.lower() not in seen_titles, f"Duplicate category title: {title}"
        seen_ids.add(cid)
        seen_titles.add(title.lower())

        clean_words = []
        seen_local = set()
        for w in words:
            w_clean = w.strip()
            wl = w_clean.lower()
            assert wl not in seen_local, f"Duplicate word '{w_clean}' inside {cid}"
            assert len(w_clean) >= 2 and len(w_clean) <= 13, f"Word length out of range in {cid}: '{w_clean}' ({len(w_clean)})"
            assert all(32 <= ord(ch) < 127 for ch in w_clean), f"Non-ASCII char in {cid}: '{w_clean}'"
            seen_local.add(wl)
            clean_words.append(w_clean)
            all_unique_words.add(wl)
            if tier == "easy":
                easy_words.add(wl)
            else:
                medium_words.add(wl)

        assert len(clean_words) >= 4, f"Category {cid} has fewer than 4 words"
        cgs = sorted(set(cat_conflicts.get(cid, [])))
        categories.append({
            "id": cid,
            "title": title,
            "domain": domain,
            "exclusive_group": excl_group,
            "tier": tier,
            "conflict_groups": cgs,
            "words": clean_words,
        })

    catalog = {
        "version": 1,
        "summary": {
            "category_count": len(categories),
            "unique_word_count": len(all_unique_words),
            "easy_category_count": sum(1 for c in categories if c["tier"] == "easy"),
            "medium_category_count": sum(1 for c in categories if c["tier"] == "medium"),
            "easy_unique_words": len(easy_words),
            "medium_only_unique_words": len(medium_words - easy_words),
        },
        "categories": categories,
    }

    with open(CATALOG_OUT, "w", encoding="utf-8") as f:
        json.dump(catalog, f, indent=2, ensure_ascii=True)

    print("CATALOG BUILD OK:")
    print(json.dumps(catalog["summary"], indent=2))
    assert catalog["summary"]["category_count"] >= 500, "Need >= 500 categories"
    assert catalog["summary"]["unique_word_count"] >= 3000, "Need >= 3000 unique words"


if __name__ == "__main__":
    build_catalog()
