---
trigger: model_decision
description: Guardrails for Merge Bubbles core gameplay, custom 2D bubble physics, drag-and-drop, word typography, category completion, and 2,350-level data. Load before touching scripts/game/, scripts/core/, or board interactions.
---

# Gameplay & Physics Guardrails

## Protected Modules (Do Not Alter Unless Explicitly Requested)
- `cohere/scripts/game/board_controller.gd`, `bubble_entity.gd`, `drag_session.gd`, `tutorial_controller.gd`
- `cohere/scripts/core/merge_rule_engine.gd`, `animation_config.gd`, `level_repository.gd`, `level_solver.gd`, `level_schema.gd`
- `cohere/data/levels/levels.json` (`2,350` solver-verified levels)

## Non-Negotiable Physical & Interaction Behavior
- Soft elastic bounce (`BUBBLE_RESTITUTION = 0.38`), direction-aware squash/stretch, gravity (`GRAVITY = 1280.0`), low-friction tangential angled deflection, free-position drops in empty space, and automatic support-removal cascading.
- Cosmetic elemental themes (`Ocean`, `Fire`, `Ice`, `Heaven`) and animal mascots are purely visual—never add burning/freezing damage, float-up gravity changes, or collision bodies to decorative elements.
- Word labels remain attached in parent `VisualRoot` hierarchy with centered adaptive fitting on `4/4` category transformations.
- Existing tests (`test_rules.gd`, `test_solver.gd`, `test_bubble_gravity.gd`, `test_bubble_support.gd`, `test_free_drag_physics.gd`, `test_soft_elastic_physics.gd`, `test_angled_collision_physics.gd`, `test_word_animations.gd`, `test_category_title_layout.gd`, `test_audio_and_drag.gd`) must stay passing with zero relaxed assertions.
