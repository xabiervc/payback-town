# Risks with Sources — Roblox Community Standards

All sources cited from create.roblox.com/docs unless noted otherwise.

## Roblox Community Standards (create.roblox.com/docs/standards)

The Roblox Community Standards (as of the project's knowledge cutoff) establish the following rules relevant to Payback Town:

| Standard | Requirement | Payback Town status |
|----------|-------------|---------------------|
| Kid-safety | Content must be suitable for children under 13 | PASS — woodland tone, no violence, pranks instead of theft |
| Real-money wagering | No real-money gambling mechanics | PASS — no gacha, no real-money wagering |
| Predatory gacha | No randomized paid rewards with obscured odds | PASS — no gacha in demo |
| Cross-server abuse | No abuse of cross-server features to harm players | PASS — server authoritative, idempotent payback actions |
| Player data privacy | No PII, anonymous player IDs | PASS — UUID-based player_id, no PII |
| Exploit prevention | Server-authoritative, client never grants itself value | PASS — all value changes server-authoritative |

## Age/content guidelines for "payback" theme

The term "payback" carries connotations of retaliation/vengeance that could be flagged by Roblox moderation as encouraging antisocial behavior, even in a kid-safe cartoon context.

### Go/no-go decision

**GO** — but with specific wording changes:

| From (risky) | To (safe) | Reason |
|--------------|-----------|--------|
| "Steal acorns" | "Swipe a snack" / "Sneak over" | "Steal" implies criminality; "swipe" / "sneak" are mischievous but non-violent |
| "Steal" mechanic | "Prank" mechanic | "Prank" fits woodland tone; "steal" implies real-world wrongdoing |
| "They hit your village back" | "They left a prank notice" | "Hit back" implies physical retaliation; prank notices are visual/mischievous |
| "Payback visit" | "Daily visit" / "Hollow visit" | "Payback" implies revenge; neutral terms avoid moderation flags |
| "Retaliation" | "Response" / "Return prank" | Retaliation suggests escalation; response is neutral |

All player-facing strings in the Roblox i18n files use "prank", "swipe", "sneak", and neutral terms — never "steal", "hit", "retaliate", or "payback" as player-facing verbs.

### Verification note

The original Godot code used `try_daily_payback` and `steal` terminology internally (L1 requires English code identifiers — OK) but the Roblox port MUST use kid-safe player-facing strings via the I18n module. Internal code identifiers may use "payback" since they are not player-facing (L3 applies to player-facing text only).

## Risk: "steal capped 1–20 for everyone" — economy balance

The steal formula (`mini(20, randi_range(3, 8) + int(rival_rating / 20.0) + int(get_pet_bonus("payback_bonus")))`) can vary by rival rating. A player visiting a high-rated rival (Mossy, rating 55) could lose/gain more acorns than visiting a low-rated rival (Pip, rating 28).

**Mitigation**: The 1–20 clamp prevents extreme values. Pet bonus (+1 acorn for squirrel) is bounded. Daily limit (one payback per day) prevents abuse.

## Risk: DataStore budget exhaustion

DataStore has per-place budgets. Autosave after every merge, payback, decoration purchase, and prestige could exhaust the budget on high-traffic servers.

**Mitigation**: Batch saves, exponential backoff on throttling, session locking to prevent concurrent writes. Use `UpdateAsync` (not `SetAsync`) for concurrent-safe updates.

## Risk: Cross-server payback consistency

Payback actions written to a rival's inbox key must be applied atomically when the rival joins. Duplicate messages (MessagingService at-least-once delivery) could apply the same payback twice.

**Mitigation**: UUID-based action ids, `processed_action_ids` dedup set, idempotent application logic.

---
*End of risks note. Verify against live create.roblox.com/docs/standards before public release.*