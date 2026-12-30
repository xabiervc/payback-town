# Owner Playtest Guide

Step-by-step instructions for the owner to open, test, and publish the
Payback Town Roblox experience privately.

## Prerequisites

- Roblox Studio Beta installed at:
  `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-*/RobloxStudioBeta.exe`
- Roblox account signed in
- Studio API access enabled (Game Settings → Security → Enable Studio Access
  to API Services)

## Step 1: Build the Place

From the `roblox/` directory:

```powershell
rojo.exe build rojo.project.json -o output/PaybackTown.rbxlx
```

This produces `output/PaybackTown.rbxlx`.

## Step 2: Open in Studio

1. Open Roblox Studio Beta
2. File → Open Place → select `output/PaybackTown.rbxlx`
3. Wait for the place to load

## Step 3: PC Playtest

1. Click the **Play** button in Studio
2. Verify:
   - Top bar shows acorns, energy, village rating
   - 4×5 merge board appears
   - Welcome gift (+50 acorns) on first join
   - Forage (tap empty cell) creates Tier-1 Acorn
   - Merge (tap two matching tiles) creates next tier (with pop tween)
   - Collect Golden Acorn (Tier-6) frees the cell (harvest toast)
   - Buy decorations from the shop
   - Village Rating increases with decorations
   - Tutorial hints guide forage → merge → decorate → payback
   - Settings tab shows language toggle (EN/ES)
   - Rival payback: visit rival, steal acorns (async inbox for offline rival)
3. Test save persistence:
   - Make some progress (merge, buy decoration)
   - Stop playtest
   - Start playtest again
   - Verify progress is preserved

## Step 4: Mobile Playtest

1. Build and upload to a private Roblox experience (see Step 6)
2. Install Roblox mobile app on phone
3. Join the private experience
4. Verify UI scales correctly for portrait orientation (1080x1920)
5. Check for clipping or overlap on small screens
6. Test touch targets ≥ 48 dp equivalent

## Step 5: Multi-Client Payback Test (R5.5)

1. In Studio, enable multi-client playtest (Test → Start → 2 players)
2. Player A visits a rival and steals acorns
3. Player B (rival) receives incoming payback notice on join
4. Player B retaliates against Player A
5. Verify no double-application of payback actions (UUID dedup)

## Step 6: Private Publish

1. In Studio, File → Publish to Roblox
2. Create new experience or update existing
3. Set experience to private
4. Configure age guidance (kid-safe, all ages)
5. Get the experience URL for sharing

## What to Report

- Any UI clipping or overlap at phone resolution
- DataStore save/load failures
- Payback action not appearing for offline rival (inbox delivery)
- Merge/collect validation errors
- Language switch not working (EN/ES)
- Tutorial hints not advancing (forage → merge → decorate → payback)
- Welcome gift not appearing on first join

## Publishing Updates

After making code changes:

```powershell
rojo.exe build rojo.project.json -o output/PaybackTown.rbxlx
```

Then re-publish the updated .rbxlx file to the existing private experience.

## Excluded from Demo

- Ads / rewarded video (M3)
- Supabase / real backend (replaced by DataStore)
- Feud Season cross-server leaderboard
- Pet system
- Seasonal events
- Real-money items
