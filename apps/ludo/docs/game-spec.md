# Ludo Rumble: game flow and economy spec

The source of truth for every flow in the app. Numbers here match the Supabase backend in
`C:\Ludo\apps\ludo\supabase` (latest migration of each function). Section 14 lists gaps in the
reference build; this app fixes them rather than copying them.

## 0. Ground rules

- Two currencies:
  - **Coins**, the everyday currency: stakes, cup entries, most cosmetics.
  - **Gems**, the rare one: legendary cosmetics, table gifts, extra spins, the premium pass, converting to coins.
- Supporting meters: XP and Level, Season XP, weekly tournament points (which also drive leagues), and the Piggy Bank.
- The server owns the wallet. Every grant and spend is an atomic server function that pays once per match or item. The device keeps a mirror and queues offline bot-game results to replay later.
- **Guest** (anonymous session):
  - Has no server wallet, so cannot earn or spend coins or gems, stake, enter cups, buy, or gift.
  - Can play offline and free online tables.
  - Earnings go to a device-side **Guest Vault**.
- **Member** (account): the full economy. A new account starts with **1,000 coins and 20 gems**.
- **Guest → member upgrade:**
  - The same user id is kept, so progress carries over.
  - The account gets an 8-digit public ID.
  - The first wallet read collects any online match results from the last 7 days that were never paid.
- Cosmetics never change dice odds. Online dice are server-random (cryptographic bytes, mod 6).

## 1. First launch

- Intro animation, then the ad-consent form where the law requires it.
- Language follows the phone: 11 languages (en, hi, bn, mr, te, ta, gu, kn, es, pt, ar). Arabic is right-to-left. It can be changed later in Settings.
- A 4-page walkthrough (roll, race, capture, modes), skippable, shown once.
- A sign-in offer, shown once: Google (if enabled), email-only magic link, or Skip.
  - Email-only creates a guest session first and attaches the email; the email link confirms the account later.
  - While it is unconfirmed, a "pending email" card offers Check and Resend.
- Full login screen:
  - Sign up with display name (≤20 characters), username (≤16, a-z0-9\_, live availability check) and password (≥8).
  - Also: magic link, forgot password, resend verification (60 s cooldown).
  - A guest who signs up is upgraded in place, so their progress is kept.
- Stored on the device: preferences, the profile mirror, one saved offline match (vs AI or pass-and-play only), and a profile snapshot per account.
  - A guest's progress seeds a brand-new account only; one account never seeds another.
- If the server can't be reached within 5 s, the wallet is marked stale and spending is disabled.

## 2. Home: entry points

- Profile row: level and a title band:

  | Level | Title |
  | --- | --- |
  | below 5 | rookie |
  | 5+ | roller |
  | 10+ | pro roller |
  | 20+ | master |
  | 30+ | grandmaster |

- Daily spin card, opening Rewards (guests are sent to sign in).
- Resume card, when a saved offline match is unfinished or unrewarded.
- Online (only when a server is configured):
  - Quick Match with 2 / 4 / Teams. This only pre-selects; it does not start searching.
  - Royal Road (cups).
  - Weekly Tournament (closes Monday 00:00 UTC).
- Play with friends: private room, pass & play, challenge a friend, team up. The online options are disabled when offline.
- Vs computer presets: Classic, Quick 1, Quick 2, Points, Kill & Go, Teams.
- Season pass card, today's 3 missions (claimable inline), store.
- Offline setup sheet:
  - 2–8 players and a variant.
  - A Teams toggle, only with 4 players and not in Points.
  - Pass & Play: a name per seat (≤14 characters).
  - Vs AI: Easy or Smart (default Smart).
  - Starting a new game replaces the saved match.

## 3. Board rules (shared by the client engine and the server)

- 4 pieces each.
- Track: 52 squares for 2–4 players; players × 13 for 5–8 (radial board). The home column is 5 squares after the track. Finish = track + 5 (57 on 4 seats).
- Leaving the yard needs a 6, and the piece lands on its entry square. Finishing needs an exact roll; no overshoot.
- Safe squares: each entry square and a star 8 squares ahead (square % 13 ∈ {0, 8}). No captures there.
- Blocks: 2 or more same-colour pieces on a square; no other colour may land there.
- Capture: landing on a lone opponent piece (not on a safe square) sends it back to the yard.
- A bonus roll for a 6, a capture, or a piece reaching home. Three 6s in a row void the turn. No legal move passes the turn.
- Auto-move: a single distinct legal move is played automatically (identical stacked pieces count as one choice).

| Variant | Rule |
| --- | --- |
| Classic | All 4 home wins |
| Quick 1 / Quick 2 | First player with 1 / 2 pieces home wins |
| Kill & Go | Your pieces can't enter the home column until you've captured at least once |
| Points | 12 turns per player (bonus rolls stay in the same turn). Each step +1, capture +10, piece home +20. After 12 × n turns the highest score wins; ties go to most home, then most progress, then earlier seat. All 4 home still wins instantly. |
| Teams (2v2) | 4 seats only, never with Points. Opposite seats are partners: they never capture or block each other. Once all your pieces are home, you move your partner's. The pair wins when both reach the goal. |

AI (offline):

- Easy picks a random distinct legal move.
- Smart (greedy): capture the most pieces, else finish a piece, else leave the yard, else advance the furthest piece.
- Timings:

  | Action | Delay |
  | --- | --- |
  | Roll | 850 ms |
  | Pass | 550 ms |
  | One move | 650 ms |
  | Several moves | 900 ms |
  | The human's forced move (auto-play) | 350 ms |

- Everything pauses while a menu is open, the screen is unfocused, or the app is in the background.
- The human is always Red. No turn timer offline.

## 4. Offline play

- Saved after every move. Back opens a pause menu: Resume / Save & exit / How to play. No penalty for leaving.
- Reactions (vs AI only):
  - 1.5 s cooldown between your sends.
  - Bots react to captures: the victim 60% of the time, the capturer 50%.
  - Bots reply to your emoji 40% of the time after 1.3 s, with at least 2.5 s between bot reactions.
- Rewards are paid when the result screen button is pressed:
  - **Member vs AI:** a win gives +50 coins and +40 XP; a loss gives +15 XP. A result the server doesn't treat as eligible gives 10 XP.
  - At most **25 paid games per UTC day** (enforced by the server).
  - Client-reported stats are clamped per match (sixes ≤8, captures ≤6, home ≤4); they feed missions and achievements.
  - **Guest vs AI:** a win puts +50 into the vault.
  - After a loss, "Rematch" needs a rewarded ad; "Home" is free.
  - Pass & Play: no reward screen.

## 5. Online play

### Entry gates

- Needs a server and a network (otherwise: Retry or "Play offline").
- Needs a session (otherwise: "Continue as guest" or Login).

### Quick Match

- Choices: 2 / 3 / 4 seats, variant, teams (4 seats, not Points), stake.
- Queue keyed by (seats, stake, variant, teams), first come first served.
- Heartbeat: the client re-joins every 5 s; the server drops a ticket after 45 s of silence; the client shows an error only after 3 missed heartbeats.
- Team queue: a searching friend pair gets 20 s before strangers fill their other side. Two seeking pairs are merged at the older table.
- Bots:
  - Fill only free (stake 0) tables, after a human has waited ≥60 s, and only the seats still empty.
  - The pool is 50 bot accounts with human-style names, avatars and flags. The server flags them isBot, always shows them online, hides them from search, and gives them 0 coins.
  - Bot moves are scored: progress, +15 to leave the yard, +25 to reach home, +40 to capture, +1000 to win, plus random noise 0–2.
  - Human clients trigger bot turns: 700 ms to move, 900 ms to roll, plus up to 600 ms of random delay. The server plays each turn once.

### Stakes

- Values: 0 / 100 / 500 / 2,000 / 10,000 / 50,000. 10,000 needs level 10; 50,000 needs level 20. Members only.
- Charged when the match is created, as min(stake, coins).
- The winner takes 90% of the pool (10% leaves the economy). In teams, each winner gets half.
- Private rooms are capped at 2,000. Friend challenges have no stake.

### Private room (link)

- Choose seats, variant, teams and stake (≤2,000).
- Creating it gives a 6-character code (no 0/O/1/I) and a share link. One room per host; it expires after 30 min.
- Join by typing the code, pasting the invite text, or opening a /join/CODE link. A player without a session is offered guest play first, then joined automatically.

### Team up with a friend

- Creates a 4-seat team link room. Players can swap seats.
- When the host's pair holds seats 0 and 2, the host can press "Find opponents" to merge with another seeking pair.

### Friend challenge

- Members only. Pick 1–2 friends (a 2–3 player table), classic, no stake.
- The invitee gets a banner on any screen with Accept or Decline. It expires after 90 s.

### Lobby

- Each player taps Ready (or is auto-ready). When all seats are joined and ready, a countdown starts on the server clock: 3 s for private rooms, 5 s for quick play, 12 s for cup tables.
- At zero every client calls start; the server starts the match once (early callers retry after 2 s).
- Leaving a quick-play lobby before the start cancels the whole table. The host can cancel a private room. Quick-play lobbies expire after 5 min.

### In match (server-authoritative)

- Only the seat on turn may act. Every write carries a version number, and retries are idempotent.
- A submitted board is accepted only if it exactly matches a legal successor of the last state and the server's roll.
- Turn timer:
  - 20 s per roll and per move; the first turn gets 30 s.
  - The timer bar turns red at 5 s.
  - 1.5 s after the deadline, any human client claims the timeout and the server plays the first legal move.
- Lifelines:
  - 5 per player per match. Each timeout costs one, and they never come back.
  - At 0: if it's not a team table and 2+ others remain, the player is out (turns skipped) and the game goes on. Otherwise the match is abandoned and the rest win by walk-over.
  - Bots never lose lifelines.
- Leaving mid-match (after a confirmation sheet):
  - The leaver forfeits their stake and gets no coins, no XP and no game counted.
  - If it's not a team table and 2+ others remain, the game goes on. Otherwise it's a walk-over win for the rest.
  - In teams, the leaver's partner also loses.
- Reconnect:
  - Polls every 5 s in the foreground, plus realtime updates. States: connecting, live, polling, reconnecting.
  - The seat is kept on the server, and the player can't act while reconnecting.
- Reactions go over a realtime channel to all seats.
- Table gifts (members only): rose 5, punch 5, laugh 3, crown 15 gems.
  - Sent to another occupied seat. The server charges first, then the gift animation is broadcast.
  - The receiver gets nothing; the gems are destroyed.
  - Limit: 1 per 3 s per sender (server).

### Settlement (once per match)

- A game counts when it finished, or after ≥40 server versions (about 20 turns).
- Placement coins (free or staked, paid on top of any stake prize):

  | Place | Coins |
  | --- | --- |
  | 1st | 100 |
  | 2nd | 50 (needs 3+ players) |
  | 3rd | 20 (needs 4 players) |
  | Last, leavers, players who ran out | 0 |
  | Teams: each winner | 100 |

- Placement order: winner, then Points score, then pieces home, then total progress, then seat. Players who are out rank last.
- XP: a win gives 120; any other counted game gives 50.
- Stake payout:
  - Finished: the winner gets floor(pool × 0.9).
  - Walk-over: the players who stayed split the whole pool, with no cut.
  - Abandoned with nobody at fault: everyone's stake is refunded.
- Missions progress, and tournament points: +3 win, +1 counted game, none if any bot was at the table.
- "Double it": on a free-table win with coins, a rewarded ad re-pays the coins. Within 1 hour, once per match, max 3 a day.
- Guests: placement coins go to the vault, once per match.
- The result screen shows a podium, rewards, a level bar, stats and Share. "Play again" returns to the Online screen; there is no automatic rematch. After an online win it suggests a cup.

## 6. Progression

- Level L needs 100 + 40 × (L − 1) XP to reach L + 1 (level 10 = 2,340 XP total; level 20 = 8,740).
- Level-up reward: 100 + 20 × L coins and 2 gems (+10 more when L is a multiple of 5).
- All XP also counts toward Season XP and the Piggy Bank (+1 coin per XP, up to 15,000).

## 7. Daily and recurring rewards (members)

| Feature | Rule |
| --- | --- |
| Daily gift (7-day calendar) | Days 1–7 pay 100, 150, 200, 300, 400, 500, 750 coins; day 7 also pays +25 gems. Missing a UTC day restarts at day 1. Club members get +10 gems every day. |
| Comeback rescue | Coins below 100: +300, once per UTC day. After it, one rescue-boost ad gives +500. |
| Lucky spin | 4 per day. The first is free; extras cost 5 gems, or are free with a spin-ad credit or for Club members. Odds: 100c 35%, 250c 28%, 500c 17%, 1000c 5%, 5 gems 5%, 15 gems 2%, 80 XP 8%. A daily spin streak pays +25 gems every 7th day. |
| Missions | 3 per day, picked per player and date. Each is claimed separately (see the table below). |
| Season pass | Monthly (UTC), 30 tiers × 150 season XP. Free track: 80 + 10t coins, plus 15 gems at every 5th tier. Premium track (250 gems or the Pass IAP): 150 + 15t coins, plus 10 gems at tiers 5/10/15/20/25 and 50 at tier 30. |
| Rewarded ads (daily caps) | Coin +500 (4/day); gem +1 (5/day); spin credit (3/day); rescue boost +500 (1/day); double-up (3/day). No cooldowns. |
| Gems → coins | One way, 200 coins per gem, in bundles of 10 / 50 / 250 gems. |
| Referral | 2,000 coins each to the inviter and the invitee. The invitee enters the inviter's 8-digit ID, must be a member with fewer than 20 games, can't name themselves or a bot, and can have only one inviter. Paid on the invitee's first online result. |

The mission pool:

| Mission | Coins | XP | Gems |
| --- | --- | --- | --- |
| play-3 | 150 | 40 | 0 |
| win-online-1 | 300 | 60 | 2 |
| online-2 | 200 | 50 | 0 |
| beat-bot-2 | 120 | 40 | 0 |
| sixes-5 | 100 | 30 | 0 |
| capture-3 | 150 | 40 | 0 |
| home-4 | 120 | 30 | 0 |
| spin-1 | 50 | 20 | 0 |

## 8. Weekly tournament and leagues

- Points: +3 per online win, +1 per counted online game, excluding bot tables. Weeks run Monday–Sunday UTC.
- Prize for last week's rank (claimed with "Collect"):

  | Rank | Prize |
  | --- | --- |
  | 1st | 3,000 coins + 60 gems |
  | 2nd–3rd | 1,500 + 30 |
  | 4th–10th | 800 + 15 |
  | 11th–50th | 300 + 5 |
  | Anyone else with points | 100 coins |

- Leagues: Bronze → Silver → Gold → Diamond → Legend, settled from that week's points.
  - Promote at 15 / 20 / 25 / 30 points (from Bronze / Silver / Gold / Diamond).
  - Demote below 5 / 8 / 10 / 12 (from Silver / Gold / Diamond / Legend). Bronze never demotes.
  - Settled on the first read of a new week; skipped weeks count as one.
- First-ever arrival in a division pays Silver 15, Gold 25, Diamond 40, Legend 60 gems. Staying in Legend with ≥30 points pays 25 gems every week.

## 9. Royal Road (cups)

Members only. A 4-player knockout: two semi-finals in parallel, then a final. Every hall plays Quick 2, heads-up.

| Hall | Entry | Winner | Runner-up | Winner gems | Friends cups? |
| --- | --- | --- | --- | --- | --- |
| Village | 0 | 300 | 100 | 1 | ✓ |
| Merchant | 250 | 750 | 250 | 2 | ✓ |
| Knight | 1,000 | 3,000 | 1,000 | 3 | ✓ |
| Baron | 5,000 | 15,000 | 5,000 | 5 | ✓ |
| Duke | 25,000 | 75,000 | 25,000 | 8 | ✓ |
| King | 75,000 | 225,000 | 75,000 | 15 | ✗ |
| Emperor | 200,000 | 600,000 | 200,000 | 25 | ✗ |
| Legends | 500,000 | 1,500,000 | 500,000 | 50 | ✗ |

- Public cup:
  - The entry is paid when you take a seat. Only one active bracket at a time. Leaving before the start refunds the entry.
  - Seats still empty after 60 s are filled with bots, who pay no entry.
  - Prize payouts from brackets with bots are capped at 3 per day per winner (1 per day for King, Emperor and Legends).
  - Winner gems are paid only when the coin prize was paid.
  - The winner of a full 4-seat cup earns that hall's throne.
- Private cup:
  - 2–4 friends join by a 6-character code or link, and the host starts it. No bots.
  - The winner takes the whole pot. No gems, nothing for the runner-up. A throne only with 4 seats.
  - If the host leaves before the start, everyone is refunded.
- Flow:
  - The bracket screen polls every 3 s. When your round's table is seated, the app jumps to its lobby after 0.9 s, then into the match.
  - You can watch another table in your cup read-only, polled every 1.2 s.
  - Bot-vs-bot tables play in real time on the server: roll 1.6–3.2 s after the last move, move 0.9–1.8 s after the roll.
  - A table idle more than 5 min past its deadline: the player on turn loses (the human loses if a bot is on turn).
- Cup rounds are ordinary free matches, so each round won also pays 100 coins and 120 XP.

## 10. Collection Room

- Thrones: one per hall, lit once won.
- 24 achievements, each with Bronze / Silver / Gold / Platinum tiers, counted by the server. They grant no coins or gems.

| Group | Achievement (tiers) |
| --- | --- |
| Play | first-blood (captures 1/25/100/500), six-appeal (sixes 10/100/500/2,000), homecoming (home 4/40/200/1,000), veteran (games 10/100/500/2,000), hot-streak (best win streak 3/5/10/20), marathon (games in one day 5/10/20/40) |
| Arena | champion (online wins 1/25/100/500), bot-buster (bot wins 5/50/200/1,000), full-house (1/5/25/100), speed-demon (1/10/50/200), hunter (1/10/50/200), team-player (1/10/50/200), high-roller (1/10/50/200), podium-regular (1/5/20/50), diamond-hands (league division 2/3/4/5) |
| Club | crowd-favourite (gifts received 1/25/100/500), generous-heart (gifts sent 1/10/50/250), social-butterfly (friends 1/5/25/100), lucky-star (spins 1/30/150/600), daily-devotion (daily gifts 7/30/100/365), rising-star (level 5/10/20/30), collector (items owned 3/10/25/60) |
| Royal | throne-collector (thrones 1/3/5/8), kingmaker (cups won 1/10/50/200) |

- Room settings: a showcase of up to 3 items, a public/private toggle, fresh unlocks shown once. Visitors to a private room see only the name card.

## 11. Store (cosmetics)

- Kinds: Board, Dice, Pack (board + matching dice + app styling), Style (how the homes on 5–8 player boards are drawn).
- Free for everyone: classic board, ivory dice, pointed homes.

| Item | Price |
| --- | --- |
| Boards: heritage / forest / ocean | 2,500 coins |
| Board: candy | 3,000 coins |
| Boards: rose / sunset | 3,500 coins |
| Boards: neon / arctic / jade | 7,500 coins |
| Boards: holi / onam / pongal / eid / christmas | 5,000 coins |
| Boards: royal / cosmic | 480 gems |
| Board: obsidian | 600 gems |
| Board: diwali | 300 gems (on sale until 2026-11-15 23:59 UTC; owners keep it after that) |
| Dice: ruby / mint | 2,000 coins |
| Dice: gold | 2,400 coins |
| Dice: galaxy | 5,000 coins |
| Dice: midnight | 240 gems |
| Each board's signature dice | 1,200 coins |
| Pack | board price × 1.25, in the board's currency |
| Round Homes style | 2,000 coins |

- Festive boards play a visual effect (diyas, colour splashes, flowers, kolam, lanterns, snow) and never change rules.
- Buying: the server checks the price; buying an owned item just equips it.
- Guests can only equip free items. A rewarded ad gives a 24-hour board trial.
- Gifting an item to a friend: members only, paid by the sender. Not for free, already-owned or expired items.

## 12. Real money (members only, verified by the server)

| Product | Contents |
| --- | --- |
| Starter Pack (once per account) | 5,000 coins + 120 gems |
| Gems | 160 / 900 / 4,200 |
| Coins | 40k / 100k / 275k / 600k / 1.3M (anchor: 100k coins ≈ ₹100) |
| Premium Pass | for the current season |
| Piggy Bank | pays out whatever it holds, up to 15k; can be bought once it holds ≥1,000 |
| Ludo Club subscription | +31 days per order; free extra spins (still 4/day in total) and +10 gems on the daily gift |
| Tips (Coffee, Big coffee, Coffee & snack, Lunch, Dinner, Party, Patron) | grant nothing |

Purchase flow: store purchase → the client sends the receipt to `verify-purchase` → Google Play or Apple verifies it → `grant_iap` grants the contents once per (platform, order id). Guests are refused.

## 13. Other

- Friends (members only):
  - Search users; send, accept, decline or cancel requests; remove friends; challenge.
  - Presence heartbeat every 30 s (online / in-game / away / offline); a friend is shown offline after 75 s of silence.
- Notification inbox: up to 30 entries, live via realtime; tapping one opens the lobby or Friends.
- Profile:
  - Level, and a rank: welcome, then "regular" at 5+ wins, then "champion" at 25+ wins.
  - Emoji avatar (10 choices), username, User ID (copy or share).
  - Stats: games, wins, win %, streak, best streak.
- Settings: language, theme, display name, 3D board, reduced motion, sound, high contrast, replay the tutorial, dice fairness, ad privacy, update check.
- Feedback: bug / suggestion / other, up to 2,000 characters, optional email. Limited to 5 per 10 min per user; falls back to email.
- Updates:
  - The server sets a minimum and a latest version per platform. Below the minimum the app is blocked; below the latest an update is offered (dismissible, remembered per version).
  - Over-the-air updates prompt when ready.
- Delete account: members only, with a confirmation; everything is removed.
- Not built: review prompt, push or local notifications.

## 14. Known gaps in the reference build (this app fixes them)

| Gap in the reference build | Fix in this app |
| --- | --- |
| Guest vault: pass-and-play pays +50 when Red wins, and guest bot wins have no daily cap. | Only vs-AI wins pay the vault, under the same 25/day cap. |
| Bot wins over the cap: the result screen still shows +50 after the 25/day cap. | The result shows what was actually paid. |
| Stake prize display: placement coins are added to the pool share, and 2v2 shows the full prize instead of each winner's half. | Show each part correctly. |
| Cup runner-up refunds aren't covered by the bot-bracket daily cap (Village creates 100 coins). | Cap them too. |
| Points + Teams can be queued online, then settles as pairs. | Refuse that combination. |
| full-house can't be earned: it needs a 6-player table, but online tables are at most 4. | Adjust it so it can be earned. |
| Leaving keeps your streak: a leaver's win streak and games count are untouched. | Leaving ends the streak. |
| Referral pays on any first online result (even a 0-coin forfeit), with no limit per inviter. | Pay on a real result, with a limit. |
| IAP: receipts are deleted with the account, so an order can be granted again on another account. iOS takes the first matching receipt line and has no subscription expiry check. | Keep receipts; check the right line and expiry. |
| The 25/day bot-game cap also counts the vault claim. | It doesn't count the vault claim. |
