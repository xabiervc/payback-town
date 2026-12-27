# Payback Town — Age Rating Questionnaire (DRAFT)

**This document is a DRAFT for internal review only. It must be reviewed by a qualified legal/regulatory professional before publication.**

## Game Description
Payback Town is a merge-2 game with a daily asynchronous "payback" mechanic. Players:
- Merge items to grow their village
- Once per day, visit a rival to steal resources (repaid with retaliation the next day)
- Collect and upgrade pets with stacking passive bonuses
- Earn prestige through weekly Feud Seasons
- Are designed with kid-safe tone and R12 compliance (rewarded video only, player-initiated)

## Content Classification

### Violence
- **Mild**: Players can be "hit back" with a prank after visiting a rival. No gore, no blood, no weapons.
- **Details**: Prank animations involve comic comic animations (e.g., a pie in the face, a bucket of water). No hitting animations.

### Language
- **Very Mild**: Mild cartoonish language. Name-calling is limited to "Raccoon," "Fox," "Hedgehog," "Owl," "Squirrel" (pet names from I18n).
- **Details**: All player-facing text goes through the I18n system (EN/ES dictionaries). No profanity.

### In-App Purchases
- **Optional**: Pets are bought with in-game acorns (earned by playing).
- **No pay-to-win**: The steal amount is capped 1–20 for everyone; no player can gain advantage through spending.
- **No real-money transactions**: This draft assumes no real-money commerce; all commerce is in-game only.

### Ads
- **Rewarded video only**: Players choose to watch a rewarded video for a bonus (double mission reward, +1 merge energy).
- **No interstitials**: Zero interstitial ads anywhere in the game (Iron Rule R12).
- **Player-initiated**: The player chooses when to watch an ad.
- **Daily cap**: Maximum 5 rewarded views per day per player.

### Data Collection
- Anonymous sign-in only (no email, name, location)
- Game state data stored via Supabase backend
- No personal information collected beyond the anonymous player ID

## Age Rating Questionnaire

| Category | Rating Level |
|----------|------------|
| **ESRB** | E (Everyone) |
| **PEGI** | PEGI 3 |
| **USK** | USK 3 |
| **CERO** | CERO A |

## Content Checklist

- [x] **Mild cartoon violence only** (prank animations only)
- [x] **No profanity or offensive language**
- [x] **No real-money transactions** (in-game currency only)
- [x] **No interstitials** (Iron Rule R12)
- [x] **Reward-based ads only** (player-initiated)
- [x] **Steal amount capped 1–20** (R12 compliance)
- [x] **No predatory gacha**
- [x] **Kid-safe tone and visuals**

## Data Checklist

- [x] **Anonymous sign-in only** (no personal data)
- [x] **No email/phone collection**
- [x] **No location tracking**
- [x] **No third-party analytics beyond what's needed**
- [x] **Supabase RLS enforces player-only data access**

## Store Platform Compliance

- **Google Play Described**: Ages 4+
- **Apple App Store**: Ages 4+

## Additional Notes

- **Pay-to-win prevented**: The steal amount capped 1–20 for everyone, regardless of spending.
- **No data selling**: Player data is never sold to third parties.
- **COPPA compliant**: Designed for ages 4+; no personal information collected.

---

*This document is a DRAFT for internal review only.*