# Mosswick — UI generation prompts

Ready-to-paste prompts for generating **game** screens (not app screens) and art. Screen contents
follow `game-spec.md` §10.

**How to use**

- **Screens** (Google Stitch, Figma Make, Uizard): paste the **Game style block** (§3) first, then
  the **Avoid block** (§4), then one screen prompt (§5).
- **Art** (Midjourney, Adobe Firefly, Leonardo): use the prompts in §6. They already include the style.
- Generate several variations, pick the best, then finish the design in Figma.
- The puzzle board is drawn in code in Godot. Use generated boards only as a guide to the look.

---

## 1. Why the first designs looked like an app

| Looks like an app | Looks like a game |
|---|---|
| Flat page colour behind everything | An illustrated scene behind every screen |
| Thin white cards with light shadows | Panels that are objects: wooden signs, parchment, stone, leafy frames |
| Flat buttons | Chunky glossy 3D buttons: top shine, thick bottom edge, bounce |
| Small grey text, many words | Few words, big bold rounded text with an outline or shadow |
| Plain headings | Titles on ribbon banners or carved signs |
| List rows and dividers | Big icons, tiles and illustrated items |
| A bottom tab bar | Big round illustrated icon buttons with red notification dots |
| Nobody on screen | Characters on screen: the owl, red pandas |
| Static | Sparkles, glow, sun-rays behind rewards, bouncing icons |

---

## 2. Colour palette ("Storybook Dusk")

### Day: village and menus

| Token | Hex | Use |
|---|---|---|
| paper | `#F6EFE3` | Parchment panels |
| card | `#FFF9F0` | Inner panels, the puzzle board backing |
| bark | `#3E2F26` | Main text |
| bark-soft | `#7A6656` | Secondary text |
| moss | `#6E9B6B` | Brand green |
| sage | `#9DB89A` | Leaves, decoration |
| terracotta | `#D98E6A` | Secondary call to action, badges |
| acorn | `#C98B3C` | Acorn currency |
| amber-glow | `#FFC56B` | Glow, highlights, hint light |
| rose | `#D9606A` | Rule breaks, errors |
| success | `#7FB77E` | Solved, perfect |

### Dusk: districts and night scenes

| Token | Hex | Use |
|---|---|---|
| night | `#1F2140` | Deepest background |
| indigo | `#2E3159` | District background |
| dusk-card | `#3B3E6B` | Panels on dusk |
| plum | `#5B4A7A` | Accents, gradients |
| moon | `#EDE6D6` | Text on dusk |
| star | `#FFF4D6` | Stars, sparkles |

### Game materials (brighter, for buttons and frames)

Game buttons need more contrast than app buttons. Each button has three tones: a top shine,
the face, and a thick bottom edge.

| Material | Shine | Face | Bottom edge | Use |
|---|---|---|---|---|
| Leaf-green button | `#9BDB84` | `#5FAE57` | `#3C7A38` | Play, Next, main actions |
| Honey-gold button | `#FFE08A` | `#F4B942` | `#B97F1E` | Rewards, Claim, purchases |
| Terracotta button | `#F5B191` | `#E07B52` | `#A9502F` | Watch ad, secondary |
| Sky button | `#BFE6F7` | `#6FB7DA` | `#3F7FA3` | Info, Daily |
| Wood frame | `#C98A55` | `#A8693F` | `#6E4126` | Signs, panel borders, shelves |
| Stone frame | `#D8D2C8` | `#B3AA9C` | `#7D7468` | Locked items, Observatory |
| Parchment | `#FFF6E2` | `#F3E3C3` | `#D6BF93` | Panels, scrolls, journal pages |
| Notification dot | — | `#E5484D` | white ring | New items, claimable rewards |

### District accents

| District | Main | Accent | Light |
|---|---|---|---|
| Village (day) | moss `#6E9B6B` | terracotta `#D98E6A` | paper `#F6EFE3` |
| Observatory Hill (night) | indigo `#2E3159` | teal `#6FA8B5` | star `#FFF4D6` |
| Lantern Garden (dusk) | plum `#5B4A7A` | coral `#F08A6B` | amber `#FFC56B` |
| Whispering Woods (dusk) | forest `#2F4A3A` | moss `#6E9B6B` | gold `#F2C46D` |
| Dragon Roost (night) | slate `#3A3445` | ember `#C2553D` | gold `#E8B04B` |

### Board regions: colour + pattern (up to 10)

The board always sits on a cream (`#FFF9F0`) panel inside a wooden frame, so the same pastels work by
day and by night.

| # | Colour | Hex | Pattern |
|---|---|---|---|
| 1 | Sage | `#B9D3B0` | small leaves |
| 2 | Peach | `#F3C9A8` | dots |
| 3 | Sky | `#B8D4E8` | waves |
| 4 | Lavender | `#CFC2E6` | diagonal stripes |
| 5 | Butter | `#F2E3A6` | cross-hatch |
| 6 | Rose | `#EBB9C0` | small circles |
| 7 | Mint | `#BFE3D6` | fine grid |
| 8 | Sand | `#E3D3BC` | horizontal stripes |
| 9 | Lilac grey | `#D6D0DE` | zigzag |
| 10 | Coral | `#F0B7A0` | small triangles |

### Type

- Headings and buttons: **Fredoka Bold**, with a 2–3 px darker outline or drop shadow.
- Small text: **Nunito Bold**. Keep it rare.

---

## 3. Game style block (paste first)

```
Mobile GAME user interface (not an app) for "Mosswick: Puzzle Village", a cozy fantasy puzzle game. Portrait phone 1080x1920. Looks like a polished casual mobile game such as top cozy puzzle and decorating games.
Every screen has a full-screen ILLUSTRATED background scene (storybook village, garden or night sky), slightly blurred or darkened behind panels.
Panels are physical objects: carved wooden signboards with thick wood frames (#A8693F, dark edge #6E4126), parchment scrolls (#FFF6E2), mossy stone tablets, leafy vine borders. Panels have thick rounded borders, inner shadow, little moss and leaves growing on the corners.
Buttons are big, chunky, glossy 3D candy buttons: rounded, top shine highlight, thick darker bottom edge, soft drop shadow. Main button leaf-green (#5FAE57, shine #9BDB84, edge #3C7A38); reward button honey-gold (#F4B942, shine #FFE08A, edge #B97F1E); secondary terracotta (#E07B52, edge #A9502F).
Titles sit on curved ribbon banners or carved wooden signs. Text is short, big, bold, rounded (Fredoka Bold), white or cream with a dark outline and drop shadow.
Top HUD: currency capsules (acorns, hints) with the icon overlapping the left edge and a small green "+" button on the right.
Big illustrated round icon buttons instead of tab bars, with red notification dots (#E5484D).
Characters on screen: a friendly round owl guide in a moss-green scarf, and chibi red pandas — round faces, big ears, white face markings, big glossy eyes, pink blush, rusty orange fur and a striped fluffy tail.
Rewards shown as large shiny icons with glowing sun-rays and sparkles. Warm, magical, soft lighting, storybook painted style, depth and layering.
```

## 4. Avoid block (paste second)

```
AVOID: web app or e-commerce look, Material Design, flat white cards, thin borders, thin dividers, list rows, small grey text, paragraphs of text, standard app bottom tab bar, plain flat buttons, empty flat page backgrounds, stock icons, corporate or minimal UI. Do not put text inside puzzle grid cells.
```

---

## 5. Screen prompts

### 5.1 Splash / loading

```
Loading screen. Full-screen painted illustration of the village of Mosswick at dawn: stone cottages half-covered in soft moss, mist, warm light in windows, a few red pandas peeking from bushes. Big game logo "Mosswick" in chunky rounded cream letters with a thick moss-green outline, leaves and moss growing on the letters, a small wooden sign under it reading "Puzzle Village". At the bottom a wooden-framed loading bar filling with glowing green moss, and a tiny red panda running along it.
```

### 5.2 Story intro (3 pages)

```
Story scene, page 2 of 3. Full-screen painted illustration of a small cottage completely overgrown with moss, an old brass key glowing on the doorstep, the owl guide sitting on the fence. At the bottom a parchment scroll panel with curled ends: title on a small ribbon "Grandma's Cottage", one short line "Mosswick is asleep under the moss. Wake it up!" A big leaf-green 3D button "Next" and a small wooden "Skip" sign in the top-right corner. Three leaf-shaped page dots.
```

### 5.3 Village (home)

```
Game home screen. Full-screen painted village scene in daytime, seen from slightly above, filling the whole screen: restored cottages with gardens, a well, a bakery; some buildings still covered in thick moss with a glowing "Restore" hammer bubble and acorn price above them. Red pandas wander the paths. Paths lead off the screen edges to districts: a hill with an old telescope under a starry sky patch, a garden with paper lanterns, a dark forest edge; locked ones covered in moss with a stone padlock.
Top HUD: owl-face level badge on the left with a small XP bar; on the right two currency capsules (acorn "1,240", hint lamp "6") each with a green "+" button.
Left side: a column of big round illustrated icon buttons — Daily Puzzle (calendar with a flame, red notification dot, "12" streak), Quick Play (dice-leaf icon), Festival event (lantern with timer "2d").
Right side: round icon buttons — Collection (open journal), Shop (little market stall), Settings (gear made of twigs).
Bottom centre: a huge glossy leaf-green 3D "PLAY" button with "Level 37" under it, framed by leafy vines, a red panda sitting on top of the button.
```

### 5.4 Restore building (popup)

```
Popup over the dimmed village. A big wooden signboard panel with a ribbon title "The Old Bakery". Inside, a parchment area showing the bakery as a painted illustration: left half covered in moss, right half restored and glowing, a sparkly arrow between. Under it a large honey-gold 3D button with an acorn icon and "350". Three round wooden slots below showing roof styles (one selected with a glowing ring, one locked with a stone padlock). A round red "X" close button on the top-right corner of the frame. The owl guide peeks from the side holding a hammer.
```

### 5.5 District map (Lantern Garden)

```
Level map screen for "Lantern Garden" at dusk. Full-screen painted garden scene in plum and indigo, hedges, ponds, fireflies, strings of glowing lanterns. A winding stone path climbs up the screen with level nodes: completed levels are lit paper lanterns with a small number and up to 3 tiny leaf marks; the current level is a big glowing golden lantern with a red panda standing next to it and a bouncing arrow; future levels are unlit lanterns; a big treasure-chest node every 10 levels.
Top: a wooden sign banner "Chapter 3 · Lantern Walk" with a moss progress bar "7/10" and a small preview bubble of the reward "Glass Lantern". Top-left round back button (wooden), top-right acorn capsule. Bottom: big glossy leaf-green "PLAY 27" button.
```

### 5.6 District map (Observatory Hill)

```
Level map screen for "Observatory Hill" at night. Full-screen painted night scene: deep indigo sky full of soft stars, an old stone observatory with a brass telescope on a grassy hill. Level nodes are glowing stars on a winding hill path; completed stars connect with thin golden lines that draw a constellation in the sky; the current level is a big pulsing star with a sleepy red panda in a nightcap beside it. Top: a stone tablet banner "Chapter 2 · The Little Bear" with progress "4/10". Round wooden back button, acorn capsule. Bottom: big glossy leaf-green "PLAY 14" button.
```

### 5.7 Puzzle (Village, daytime)

```
Puzzle gameplay screen. Background: a blurred painted village garden scene in daylight.
Top: round wooden back button left; a small ribbon "Level 3" in the centre; hint-lamp capsule right.
Centre: the puzzle board inside a thick carved WOODEN FRAME with moss and tiny flowers on the corners. Inside, a 7x7 grid on cream. 7 irregular regions, each a DIFFERENT pastel colour with its own subtle pattern: sage #B9D3B0 leaves, peach #F3C9A8 dots, sky #B8D4E8 waves, lavender #CFC2E6 stripes, butter #F2E3A6 cross-hatch, rose #EBB9C0 circles, mint #BFE3D6 grid; thick soft borders between regions. Some cells hold cute chibi red panda heads (big ears, white face markings, pink blush, a striped tail peeking out); other cells show a soft brown ×. Two red pandas touching diagonally are blushing and flustered with a soft rose ring. No text inside cells.
Above the board, a small parchment strip with three icons explaining the rules: one per row, one per column, one per colour, no touching.
Bottom: a row of 4 big round glossy 3D buttons with icons — Undo (curved arrow), Mark (×), Hint (glowing lamp, honey-gold, with a red "6" badge), Restart. The owl guide sits on the edge of the board frame.
```

### 5.8 Puzzle (Observatory, night)

```
Puzzle gameplay screen at night. Background: blurred painted night sky with stars and the observatory silhouette.
Top: round stone back button, small ribbon "Observatory · 42", hint-lamp capsule.
Centre: the board inside a carved STONE frame with brass star ornaments on the corners. 10x10 grid on cream, 10 pastel regions each with its own pattern (sage leaves, peach dots, sky waves, lavender stripes, butter cross-hatch, rose circles, mint grid, sand stripes, lilac zigzag, coral triangles). Pieces: red pandas wearing tiny blue nightcaps with a golden star. A small glowing badge above the board: "2 stars per row, column and colour". No text inside cells.
Bottom: 4 big round glossy buttons — Undo, Mark, Hint (honey-gold, glowing), Restart.
```

### 5.9 Hint

```
Puzzle screen with a hint. The board is darkened except one column and one region, which glow with a bright golden outline and sparkles. The owl guide pops up from the bottom-left holding a lantern, pointing at the glowing column. A rounded parchment speech bubble with a curled tail: title "Only one place!" and one short line "The blue patch fits only in this column." One big leaf-green 3D button "Show me" and a small wooden "Got it" button.
```

### 5.10 Level complete

```
Level complete screen. Background: the finished board glowing, with confetti of leaves and petals. A huge ribbon banner "SOLVED!" in chunky cream letters with dark outline at the top, golden sun-rays spinning behind it. Under it three big leaf badges (all filled, glowing) and a "PERFECT" stamp. A wooden panel shows rewards as big shiny icons with sparkle: an acorn pile "+25" and a new collectible card flipping in: a red panda holding a paper moon lantern, label "NEW!". Red pandas cheering and jumping around the panel.
Buttons: a terracotta 3D button with a video icon "x2" ; a huge glossy leaf-green "NEXT" button; a small round home button.
```

### 5.11 Daily puzzle

```
Daily puzzle screen. Background: painted village square at morning with a big notice board. The main panel is a parchment calendar pinned to the wooden notice board: solved days stamped with a green leaf stamp, perfect days with a golden acorn stamp, today glowing with a pulsing ring. At the top a ribbon "Daily Puzzle" and a big flame badge "12 day streak!" with a red panda holding a tiny torch. Rewards preview row on the board: day 7 chest, day 14 golden chest. Bottom: big glossy leaf-green "PLAY TODAY" button. A small round snowflake-leaf icon "Freeze x1".
```

### 5.12 Collection (Panda Journal)

```
Collection screen. Background: a cozy cottage desk at night with candlelight. Centre: a big open leather journal book with paper pages. Left page: grid of round photo-sticker slots with collected red pandas in colour (scarf, nightcap, lantern, leaf-crown, eggshell-helmet versions), uncollected shown as dark silhouettes with "?" ; rare ones have a golden frame and sparkle. Right page: a large drawing of the selected red panda with its name on a ribbon "Lantern Panda" and a small stamp "Lantern Garden". Bookmark tabs sticking out of the book edge with district icons (cottage, star, lantern, feather, egg). Progress ribbon at the top "23 / 60 found".
```

### 5.13 Shop

```
Game shop screen. Background: inside a cozy wooden village market stall with a striped awning, hanging lanterns and plants. Items sit on wooden shelves as illustrated objects with price tags as glossy buttons:
Top: a big highlighted wooden crate "Supporter Bundle" with a golden-roof cottage, a pile of hint lamps and a "No Ads" badge; ribbon "BEST VALUE"; honey-gold button "$4.99".
A shelf with a "Remove Ads" item: the owl holding a crossed-out TV sign; button "$2.99".
A shelf with three hint-lamp bundles growing in size (small pile, basket, overflowing chest) with buttons "$0.99", "$1.99", "$3.99", the middle one with a red "POPULAR" ribbon.
A shelf of decoration packs as little painted village dioramas (Autumn, Festival, Winter).
A shopkeeper red panda with an apron behind the counter. Top HUD with acorn and hint capsules, round wooden back button.
```

### 5.14 Settings

```
Settings popup over the dimmed village. A big wooden signboard panel with a ribbon title "Settings" and a round red X close button. Inside on parchment: rows of big chunky icon toggles — Music (note), Sound (bell), Haptics (vibrating leaf) — each a large leaf-shaped toggle switch (green = on). A row "Tap to place" with a two-sided wooden switch. A row "Colour-blind patterns" with a toggle. Two big glossy buttons at the bottom: sky-blue "Language" with a globe and terracotta "Replay Tutorial". Small wooden buttons: Privacy, Credits, Restore purchases. Few words, big icons.
```

### 5.15 Popups

```
Popup: out of hints. A small wooden-framed parchment panel over the dimmed puzzle, the owl guide sitting on top of the frame looking apologetic, holding an empty lantern. Ribbon title "Out of Hints!". Two big options as illustrated tiles: left "Watch video" with a TV icon and "+1 lamp" (terracotta button "FREE"); right a basket of hint lamps "x10" (honey-gold button "$0.99"). Round red X close button.
```

```
Popup: expert challenge in Dragon Roost. A stone-and-ember framed panel with glowing cracks, ribbon title "EXPERT!". Three dragon eggs as lives in a row, glowing warm. One short line "Wrong egg = lose a life". A red panda in an eggshell helmet looking brave. Big honey-gold 3D button "START" and a small wooden "Later" button.
```

---

## 6. Art prompts (Midjourney / Firefly / Leonardo)

Add `--ar 9:16` for backgrounds and `--ar 1:1` for icons, pieces and characters in Midjourney.

### Red panda characters (approved 2026-11-19)

![Red panda board pieces](art/redpanda-board/preview.png)

The **board pieces are already drawn** as layered SVGs in `art/redpanda-board/` (tail, body, 6 faces,
5 accessories; stack tail → body → face → accessory). Use the prompts below only for the **full-size art**:
journal pages, rewards, story scenes, the shop, ads. Attach `art/redpanda-board/preview.png` as the
character reference so the AI art matches the board pieces.

| Name | District | Look |
|---|---|---|
| **Maple** | Village (mascot) | Moss-green knitted scarf |
| **Starlight** | Observatory Hill | Blue nightcap with a golden star, sleepy |
| **Lantern** | Lantern Garden | Holds a glowing red paper lantern |
| **Fern** | Whispering Woods | Leaf crown with a pink flower |
| **Ember** | Dragon Roost (rare) | Cracked eggshell helmet with little red horns |

**Main character sheet**
```
Cute chibi red panda character for a cozy mobile puzzle game, matching the attached reference: big round head, large rounded ears with dark insides and cream fluff, white eyebrow spots, white cheeks and muzzle, rusty-red tear marks under the eyes, big glossy dark eyes with sparkle highlights, pink blush, small dark nose, rusty orange fur (#F08A4B to #BF5229), dark brown paws, thick striped fluffy tail. Storybook painted style, soft lighting, soft dark-red contour, transparent background. Character sheet: front, three-quarter, sitting, walking, hugging its tail.
```

**District versions (full size)**
```
The same chibi red panda (use the attached reference) in 5 versions side by side, each with a small name label: "Maple" with a moss-green knitted scarf; "Starlight" sleepy in a blue nightcap with a golden star; "Lantern" holding a glowing red paper lantern; "Fern" with a crown of green leaves and a small pink flower; "Ember" wearing a cracked dragon eggshell helmet with little red horns. Storybook painted style, soft lighting, transparent background, consistent character.
```

**Full-body emotes (for result screens, popups and ads)**
```
Character sheet of the same chibi red panda (use the attached reference) showing 6 full-body emotes, each with a small label:
1. "Hi!" — waving one paw, tail swishing, happy closed eyes.
2. "Too close!" — blushing, covering its face with both paws and hiding behind its fluffy tail, tiny sweat drop.
3. "Hmm?" — head tilted, one paw on its chin, a small question mark.
4. "Yay!" — jumping with both paws up, mouth open, sparkles and leaves flying.
5. "Perfect!" — sparkling heart eyes, hugging a shiny golden acorn.
6. "Sleepy" — curled up asleep wrapped in its own striped tail, "z z".
Storybook painted style, soft lighting, transparent background, consistent character.
```

**Collectible costumes and rares**
```
The same chibi red panda (use the attached reference) in 6 collectible versions side by side, each with a name label:
1. "Blossom" — pink cherry blossoms on its ears, spring.
2. "Pumpkin" — sitting in a carved little pumpkin with a warm glow, autumn festival.
3. "Snowy" — red knitted hat and mittens, snowflakes, winter.
4. "Festival" — tiny paper-lantern hairclip and a festival sash.
5. "Arctic" — rare snow-white fur with icy blue ear tips.
6. "Golden" — legendary shiny golden fur with sparkles and a soft halo glow.
Storybook painted style, soft lighting, transparent background, consistent character.
```

**Village background (day)**
```
Cozy storybook village of stone cottages partly covered in soft green moss, winding paths, small gardens, warm morning light, painted mobile game background, soft rounded shapes, palette cream #F6EFE3, moss green #6E9B6B, terracotta #D98E6A, bark brown #3E2F26, three-quarter top-down view, calm and magical, lots of space for UI at top and bottom
```

**Observatory Hill (night)**
```
Old stone observatory with a brass telescope on a grassy hill at night, sky full of soft stars and faint constellations, deep indigo #2E3159 and night blue #1F2140, warm amber window light #FFC56B, storybook painted mobile game background, soft shapes, cozy
```

**Lantern Garden (dusk)**
```
Magical garden at dusk with hedges, a small pond and hundreds of glowing paper lanterns on strings, plum #5B4A7A to indigo sky, warm amber #FFC56B and coral #F08A6B light, fireflies, storybook painted mobile game background, soft shapes, cozy
```

**Whispering Woods (dusk)**
```
Enchanted mossy forest at golden hour, tall soft trees, small cute songbirds on branches, beams of gold light #F2C46D, deep forest green #2F4A3A and moss #6E9B6B, storybook painted mobile game background, soft shapes, cozy
```

**Dragon Roost (night)**
```
Cozy mountain cave nest at night with glowing dragon eggs in soft nests, warm ember light #C2553D and gold #E8B04B, slate stone #3A3445, small friendly baby dragons, storybook painted mobile game background, soft shapes
```

**UI kit sheet (frames and buttons)**
```
Mobile game UI kit sprite sheet, cozy storybook fantasy style: carved wooden panel frames with moss on the corners, parchment scroll panels, mossy stone tablet panel, curved ribbon title banners (green, gold, terracotta), chunky glossy 3D candy buttons in leaf-green, honey-gold, terracotta and sky-blue with top shine and thick bottom edge, round icon buttons, currency capsule bars with plus buttons, red notification dots, leaf-shaped toggle switches, progress bars filled with glowing moss, close X button. Clean separated elements on a plain background, game asset sheet.
```

**Owl guide**
```
Friendly round owl mascot for a cozy puzzle game, soft brown and cream feathers, big kind eyes, small knitted moss-green scarf, holding a tiny lantern, storybook painted style, no outlines, full body, poses: waving, pointing, thinking, apologetic, celebrating, transparent background
```

**App icon**
```
Mobile game app icon, a cute chibi red panda (big ears, white face markings, pink blush) peeking out of a mossy cottage window with warm amber light, cream-to-sage background, rounded square, bold simple shapes readable at small size, storybook painted style, no text
```

**Logo**
```
Game logo "Mosswick" in chunky round friendly lettering, cream letters with thick moss-green outline and soft shading, small leaves and moss growing on the letters, a tiny red panda sitting on the "M", small wooden sign below reading "Puzzle Village", transparent background, storybook game style
```

---

## 7. Licensing reminder

- Adobe Firefly output is commercially safe.
- Midjourney output is fine on a paid plan.
- Read the terms of any free AI tool before shipping its output.
- Downloaded assets stay CC0 only.
