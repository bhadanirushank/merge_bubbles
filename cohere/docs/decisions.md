# Decisions & Assumptions

## Locked product decisions (from JJ, Dec 2026)
- D-001 Positioning: cozy word-rescue adventure, Ark hub, four realms.
- D-002 Monetization: none. No ads, no IAP, no subscriptions, no paywalls. Coins only from play.
- D-003 Lives/hearts: keep, free timer refill + coin refill; Practice Heart stays.
- D-004 Name: "Word Ark: Animal Rescue" (store), "Word Ark" (display). Trademark check by JJ before submit.
- D-005 Native features: Local notifications only (+ haptics and reduce-motion through the same first-party plugin). No Game Center, iCloud, widgets.
- D-006 Engine: keep existing Godot version and language. Min iOS 15.6. iPhone + iPad. Existing orientation.
- D-007 Preserve: core mechanics, levels' words/categories, art style, theme colors, assets, progress.

## Filled by Phase 0
- D-ENGINE: version, language, renderer, export preset name, bundle ID —
- D-PATHS: real paths + per-phase integration points —
- D-MONETIZATION-FOUND: ad/IAP code found and removal plan —
- D-ANALYTICS: analytics found? keep as-is or remove (default: remove if it only served ads; otherwise keep, declare in privacy label) —
- D-BOOSTER-NAMES: real effect of each booster → new display name —
- D-MERGE-RULE: what is a move; invalid merge behavior —
- D-FPS: 60 (change only with profiling evidence) —

## Later decisions / assumptions (append: D-xxx, phase, decision, reason)
