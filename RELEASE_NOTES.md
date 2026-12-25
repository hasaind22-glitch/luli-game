# Release notes

## 0.23.1-test (versionCode 49) — TEST build, all 40 levels unlocked
- Direct-test APK only (not a store release): preset "Android Test
  Unlock" with feature tag `luli_test_unlock_all`, app label
  "Luli TEST", same package `iq.zamzam.luli` and debug signing, so it
  installs over 0.23.0 keeping the save.
- All 40 map stones selectable (cyan ring, tap a stone to jump to it,
  TEST badge on the map); dog effectively present from level 18 on,
  cage pieces count as owned for level 17, level 1 skips the story.
- Runtime-only: test play never advances the persistent save
  (progress is written back exactly as loaded; only language/
  difficulty persist). Normal preset/progression unchanged.
- Next normal release must use versionCode >= 50 (test build is 49;
  going back to 0.23.0/code 48 would be a downgrade).

## 0.23.0 (versionCode 48) — Chapter 4 complete + ads structure
- Levels 32-40, each with a distinct mechanic: timed echo platforms,
  true/false Luli voices, underground river currents, charger-vs-crystal
  walls (with mercy bypass), vertical stalactite well, player-controls-
  dog burrow, rising-water route choice, quiet butterflies + final fate
  decision, and the final cocoon nest: false voices, echo/river routes,
  crystal wall, butterflies + dog burrow, wounded giant spider over
  rising water, free Luli by sac or threads, dog capture/rescue,
  mercy-or-kill choice, collapse escape to dawn, 3 endings from fate
  answers + final choice, multiple checkpoints (final never fully
  restarts), difficulty scaling.
- Fate questions + riddle gates for levels 32-40 (40 total each); map
  progression to level 40, chapter-4 banner and ending screens; save
  fields for ending/mercy/final checkpoint (old saves still load).
- Ads structure (`ads.gd`): test-safe gate logic, empty real-ID
  placeholders, Google test IDs in debug only, no gameplay ads,
  collapsed banner, capped transition interstitials, earned-only
  rewarded heart, labelled Masalla/Nator house ads in the map.
  No AdMob plugin/SDK or real IDs yet — see README "Ads".
- Direct-test APK signed with the debug keystore (not Play signing).

## 0.22.1 (versionCode 47)
- Butterfly cage visibility fix; boat rower/hero visibility invariant.
