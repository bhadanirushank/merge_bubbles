# Spec lint (run mentally before each phase; log issues in decisions.md)
- Every AC has trigger, behavior, Verify by.
- No AC depends on network, accounts, ads or purchases.
- Every new screen has: entry point, exit/back, empty/edge state, loading state if async, safe-area handling, reduce-motion variant, localization keys.
- Every number comes from economy config, not literals in UI code.
- No feature is hidden, remote-toggled, or time-bombed; date-based features are deterministic and offline.
