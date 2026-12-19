# Retention, money, humour, UI research (2026-12-18)

Certainty tags: [OFFICIAL] read from Roblox docs/posts this session; [DOC-SNIPPET] only seen via search summary; [OPINION] blog/forum; [MY JUDGEMENT] no source.

## 1. What discovery rewards, first-session and return loops

- Recommended For You moved from a 7-day to a 28-day retention view, bucketed day 1, days 2-7, days 8-28. Qualified play-through rate was split into play-through, session quality and spend. Roblox says over-weighting short-term engagement let thumbnail-bait games crowd out sticky ones. [OFFICIAL] https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox
- Early bounce is a negative signal; signals are per-user averages so small engaged games are not punished. [DOC-SNIPPET] https://create.roblox.com/docs/discovery-faq
- Analytics docs: focus on D1 retention and average session time first, then D7/D30, then monetisation. No numeric benchmarks are published; benchmarks need 100+ DAU and are shown in the dashboard only. `AnalyticsService:GetPlayerSegmentsAsync()` identifies players in their first 30 days so you can show extra tutorials/tooltips. [OFFICIAL] https://create.roblox.com/docs/production/analytics
- Official docs have NO prescribed 5s/1/5/15/30/60 minute beats. Treat the ladder below as [MY JUDGEMENT]: 5s control + a laugh + first banana; 1 min first bunch; 5 min first world gate/unlock; 15 min first power-up that changes movement; 30 min second world or cosmetic unlocked; 60 min a visible long goal (collection count, next world teaser).
- Daily rewards: one dev A/B test found daily rewards did not raise playtime; advice is start with 5-7 day streaks, track D7/D30 not just D2, hold out a control group. [OPINION] https://devforum.roblox.com/t/do-daily-rewards-actually-keep-players-retention/3556728 and https://rowatcher.com/news/reward-schedules-in-roblox-why-daily-login-bonuses-backfire
- Official Engagement Rewards feature package covers login streaks and playtime rewards (configurable seconds, `isHiddenOnJoin`). Use it instead of writing your own. [DOC-SNIPPET] https://create.roblox.com/docs/resources/feature-packages/engagement-rewards
- Experience Notifications [OFFICIAL] https://create.roblox.com/docs/production/promotion/experience-notifications:
  - Game needs 100+ visits, not under moderation; recipients must be opted in and 13+.
  - Send: `POST /cloud/v2/users/{userId}/notifications` (API key scope `user.user-notification:write`, key read via `HttpService:GetSecret`). Opt-in check: `GET /cloud/v2/notification-opt-in`.
  - In-game prompt (LocalScript): `ExperienceNotificationService:CanPromptOptInAsync()`, `:PromptOptIn()`, event `OptInPromptClosed`. Prompt text not customisable; not shown if under 13, already opted in, or prompted in the last 30 days.
  - Limits: 1 notification per user per day per experience; string max 99 chars; launch data 200 bytes; type `MOMENT` only. Message string is created in Creator Dashboard.
  - Rules: no dark patterns (false time pressure, bait-and-switch), must not require notifications to progress, personalised not generic.
- Invite prompts / group rewards / codes: not researched in this session; I have no verified current rules. Do not build on them without checking docs.

## 2. Non-pay-to-win monetisation, 2026

| Option | Facts | Use for a cosmetic platformer |
|---|---|---|
| Rewarded video ads | See API below. Needs 2,000 unique monthly visitors, public/unrestricted, no free-form UGC, approved maturity questionnaire, publisher 13+, ID-verified, 2FA. [OFFICIAL] https://create.roblox.com/docs/production/promotion/rewarded-video-ads | Reward = a dev product that is purchasable with Robux anyway: a cosmetic sample, a "see all bananas" hint, a retry token. Never a speed/skip advantage. Offer in the lobby, never gate progress. |
| Immersive ads | Billboards (image or video up to 30s), portal ads (door to an advertiser game). Part 8x4.5 to 32x18 studs with `AdGui`; hide for users where `PolicyService:GetPolicyInfoForPlayerAsync().AreAdsAllowed` is false. Paid per impression/teleport; payout on the 25th. Same eligibility as above. [OFFICIAL] https://create.roblox.com/docs/production/monetization/immersive-ads | Low value to immersion for a funny platformer; billboard in the lobby only, optional. Portals pull players OUT of your game, which hurts retention. Skip at first. |
| Creator Rewards (replaced engagement payouts, Premium payouts effectively superseded) | Daily Engagement: 5 Robux per Active Spender who plays 10+ minutes, if you are among their first 3 games that day. Audience Expansion: 35% of first $100 qualifying spend of new/returning users in first 60 days, needs 100+ DAU average, ID-verified. 60-day hold. Page does not mention Premium payouts. [OFFICIAL] https://create.roblox.com/docs/creator-rewards | Free money for session length: reward 10-minute sessions (the first bunch should land inside 10 min). |
| Subscriptions | API below. Robux sub: 70% every month, min 49 Robux, max 50 subs/game, benefits must last the full term. [OFFICIAL] https://create.roblox.com/docs/en-us/production/monetization/subscriptions.md | "Banana Club": monthly cosmetic crate-free skin drop, extra emote slots, profile flair. No gameplay edge. |
| Roblox Plus | $4.99/month, from 2026-04-30, replaces Premium for new sellers (Premium changes 2026-05-30). Creators get 250 Robux/month for a subscriber's first 3 months (max 750) only if signup goes through `PromptRobloxSubscriptionPurchase`. Paid private servers: up to 100 Robux per subscriber per server if 60+ minutes. Use `GetProductInfoAsync` rather than hard-coded prices. [OFFICIAL] https://devforum.roblox.com/t/introducing-roblox-plus/4567894/1 (post says dates may be inconsistent; verify) | Add one "Get Roblox Plus" button in the shop (cheap, free money). Paid private servers fit a friends' obby. |
| Game passes | One-time purchase; Roblox does not record buyers, store it yourself. Free trials for passes from 2026-12-02 (off by default; grant permanent rewards only on `GetPassOwnershipAsync` Owned). Cross-game pass sales disabled from 2026-05-30. Creators keep 70%. [OFFICIAL] https://create.roblox.com/docs/production/monetization/game-passes | Cosmetic trails, banana-skin sets, 2x collection-count display, Kevin hats. |
| Developer products | Repeatable; required for rewarded ads. | Cosmetic crates only with disclosed percentage odds (see section 4). Prefer direct-buy cosmetics. |
| Regional pricing / price optimisation | Robux subs: regional pricing on by default. Passes: scripts showing price must run client-side to show personalised price. Not otherwise verified. [OFFICIAL, partial] | Show prices from `GetProductInfoAsync` on the client. |
| UGC / avatar items with affiliate commission, emotes | Not verified this session (Plus now needed to publish avatar items per Plus post). [OFFICIAL, partial] | Park it. |

### Exact APIs

- Rewarded ads [OFFICIAL]: client `AdService:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)` (results `IsAvailable`, `PlayerIneligible`, `DeviceIneligible`, `PublisherIneligible`, `ExperienceIneligible`); server `AdService:CreateAdRewardFromDevProductId(id)` then `AdService:ShowRewardedVideoAdAsync(player, reward, placementId?)`; grant in `MarketplaceService.ProcessReceipt` after `Enum.ShowAdResult.ShowCompleted`. Also `AdService:RegisterAdOpportunityAsync(gui, placementId?)`. Rules: user clicks a button first, disclose reward, no randomised items, no forced ad, no inflated economy, never harm the character during ad. A forum report says API can return `ExperienceIneligible` while Creator Hub shows eligible [OPINION] https://devforum.roblox.com/t/rewarded-video-ads-cannot-be-shown-in-my-live-experience-the-api-returns-experienceineligible-but-the-creator-hub-says-it-is-eligible/4763102
- Subscriptions [OFFICIAL]: `MarketplaceService:PromptSubscriptionPurchase(player, subscriptionId)`, event `PromptSubscriptionPurchaseFinished`, server-only `GetUserSubscriptionStatusAsync(player, subscriptionId)`, event `Players.UserSubscriptionStatusChanged`.

## 3. What successful obby/platformer games sell, what players hate

I did not find a verified, sourced list for specific top obbies; treat this as [MY JUDGEMENT] plus one forum source. Common sellers: stage skips, coils/speed boosts, trails, auras, pets, VIP chat tags, double coins, private servers. Players push back on skips/gear that trivialise the game and on too many passes: https://devforum.roblox.com/t/ideas-to-better-monetize-my-obby/1654630 [OPINION]. Roblox's own monetisation guide says never put a paywall that blocks play. For this project: a score/world-record can never be bought; sell only identity (cosmetics), convenience that does not affect time (hints, finder), and support.

## 4. Policy risks 2026

- Paid random items: show odds as percentages summing to 100% before spending, including keys/spins; update for pity/one-time outcomes; restrict for ineligible regions. [OFFICIAL] https://create.roblox.com/docs/production/monetization/paid-random-items . Rewarded-ad rewards must not be random.
- Ads: use `AreAdsAllowed` to hide ads for ineligible users; Roblox does not guarantee ad delivery. Rewarded ads need user opt-in click. [OFFICIAL]
- Notifications dark patterns prohibited; do not gate gameplay on notifications. [OFFICIAL]
- Roblox Plus 2026-12-19: publishing fee waiver ends; Kids & Select games need a refundable per-game fee or another requirement. Relevant if you target Kids & Select. [OFFICIAL, secondhand, ambiguous] https://devforum.roblox.com/t/introducing-roblox-plus/4567894/1
- Off-platform links/under-13 ad rules: NOT verified. Do not put external links or codes for off-platform rewards in game until checked.

## 5. Humour for Gen Alpha

Sourcing is thin: sources describe absurd, self-aware "brainrot" humour and warn of saturation and "slop" backlash (https://rowatcher.com/news/the-brainrot-invasion-how-absurd-meme-games-conquered-roblox-s-charts [OPINION]). Everything below is [MY JUDGEMENT]. Principles: physical comedy and timing outlive memes; deadpan against chaos; one callback beats five new jokes; keep cutscenes under ~8 seconds and skippable; never use trademarked characters or this-month's audio; do not use brainrot character names.

12 Kevin gags (Kevin is deadpan, carries banana bunches):
1. Kevin holds a full-sized bunch at a door, door says "No fruit." He nods, leaves, returns wearing the bunch as a hat. Door opens.
2. Cutscene begins cinematic and dramatic; Kevin slips on a banana peel he dropped; camera holds on him for 3 seconds of silence; "Anyway." text.
3. Kevin counts bunches aloud, gets to 3, loses count, restarts, never finishes (callback every world).
4. NPC gives an epic speech; Kevin's only reply is a single unrelated "ok."
5. Kevin salutes the bunch before eating one banana, then immediately offers the rest to a statue.
6. A boss monkey roars; Kevin holds out a banana; the boss accepts and the fight is over (anticlimax).
7. Loading screen: Kevin stares at the camera, tooltip "He is also waiting."
8. Kevin tries to look cool leaning on a wall; wall is a hologram; he falls through; no reaction.
9. Kevin's bunch is stolen by a seagull; he calmly follows it on foot across the whole level.
10. Elevator music cutscene: Kevin rides a lift 40 seconds in real-time speed-up, only the floor number changes: "Floor 2."
11. Kevin trips over his own collected count UI: "99+" falls on him.
12. End-of-world: Kevin holds a tiny trophy shaped like a banana peel, deadpan, "I expected more."

## 6. UI for kids on phones

- Roblox docs give no numeric minimum; use 44-48 px/dp targets and 8 dp spacing (Apple/Google guidance). Keep important UI out of the bottom-left/right default control zones, scale with `UDim2`/`UIScale`/anchors for adaptive design. [OFFICIAL, partial] https://create.roblox.com/docs/production/publishing/adaptive-design
- [MY JUDGEMENT]: icon plus word on every button; high contrast (dark outline, light text, 4.5:1); at most 3-4 persistent HUD items plus one contextual prompt; one primary action per screen; shop tabs max 4; big close button top-right; no timers that flash.
- Mario-Wonder-style menus: not researched; skip until the loop is fixed.

## Do this, in this order

1. Measure first: wire `AnalyticsService` funnel events for first 60s steps and D1 (owner: no). Highest leverage, cheap.
2. Fix first 5 seconds: instant control, one gag, first banana within 10 s (no).
3. Make session length reach 10+ minutes for typical player (Creator Rewards pays 5 Robux/active spender/day; no enrolment) (no).
4. Use the official Engagement Rewards package: 7-day streak + playtime gift, A/B holdout (no).
5. Experience Notifications opt-in prompt after first banana bunch (not before); send 1 personalised message/day max (owner: create notification strings in Creator Dashboard, create Open Cloud API key + secret).
6. Cosmetic game passes: 3-5 (trail, hat, skin pack) (owner: create passes in Creator Dashboard, ID verification recommended).
7. Roblox Plus button using `PromptRobloxSubscriptionPurchase` (no owner step beyond verifying dates).
8. Cosmetic subscription "Banana Club" using `PromptSubscriptionPurchase` (owner: create subscription in Creator Dashboard).
9. Rewarded video ad in lobby, reward = disclosed cosmetic sample dev product (owner: ID verification, 2FA, maturity questionnaire, enable in Monetization, need 2,000 monthly visitors; create dev product).
10. Private-server pass / paid private servers (owner: enable in game settings).
11. Kevin gags 1, 2, 6 as the three signature cutscenes; callbacks 3/7 everywhere (no).
12. Mobile UI pass: 48 px targets, icon+word, safe zones (no).
13. Cosmetic crates with percentage odds, only if wanted (owner: dev product) - low priority due to policy risk.
14. Immersive billboard in lobby (owner: needs eligibility; low value).
15. Check unverified items before building: codes/group rewards/invite prompts, off-platform link rules, under-13 ad rules (no).
