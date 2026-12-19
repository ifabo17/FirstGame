# Brainrot Factory: Art Guide

Status: **PROPOSED, awaiting CEO approval** (Milestone 0).
Authoritative source for visual style, palette, modeling rules, creature visual briefs, and machine states.

## 1. Direction in one line

A **futuristic toy factory**: rounded industrial shapes, glossy bright machines, clean floors, soft light, small neon accents, everything moving a little. Never a gray-box map.

## 2. Palette (starting point)

| Role | Hex |
|---|---|
| Deep navy (walls, UI base) | `#18253D` |
| Industrial blue (machines) | `#3274D9` |
| Energy yellow (highlights, coins, "ready") | `#FFD447` |
| Slime green ("completed", success) | `#72E56C` |
| Purple accent (rare, research) | `#9465E8` |
| Soft white (floors, text) | `#F4F7FC` |
| Alert coral ("blocked/full") | `#FF6B5A` *(added)* |

Material colors: Scrap gray/orange, Snack gold `#F2A33A`, Slime green (translucent), Foam white/cyan `#7FE3F0`, Spark purple/yellow.

## 3. Shape and material language

- Rounded edges everywhere (bevels, cylinders, spheres). Chunky, exaggerated proportions.
- Roblox materials: `SmoothPlastic` (default), `Glass` (assembler dome, Slime), `Neon` (accents, max ~5% of a scene), `Metal` sparingly.
- Surfaces are flat-colored; textures only where they add readability (floor tiles, signage).
- One light rig: soft `Future` lighting, warm key + cool fill, low-intensity `Bloom`, subtle `Atmosphere`.

## 4. Creature standards

- Height 2–4 studs. Pivot at bottom center, facing −Z (`LookVector`) so conveyors and pedestals place them consistently.
- **Modular kit:** body, eyes (shared eye set with pupils + highlight), mouth, limbs, ears/antennae, accessory, `FX` attachment point.
- Eyes are big, glossy, and share one design across all creatures; this is the family resemblance.
- Target ≤ 25 parts or 1–3 meshes per creature. No rigs: motion is TweenService on parts (bob, squash, sway, hop).
- Every creature must read by silhouette alone at 30 studs.

### Creature visual briefs

| Creature | Body | Details | Motion | Colors |
|---|---|---|---|---|
| Toastopod | rounded toast slice, darker crust | 4 small mechanical legs, spring antenna | bouncy walk, toast-pop, antenna wiggle | orange, brown, silver, cream |
| Bubblebog | round translucent blob | white foam crown, tiny gel arms | squash/stretch, bounce, floating bubbles | lime, white, cyan |
| Plugapod | rounded plug body | robotic legs, 2 prong ears, glowing eyes, cable tail | mechanical hop, small sparks | yellow, blue, silver, purple |
| Gloopcake | cupcake | pink frosting, green gel arms, sprinkles, big smile | frosting wobble, small jumps | pink, green, pastel yellow |
| Cloudini | small cloud | purple lightning horns, glowing eyes, orbiting sparks | hover, slow spin, controlled zap | white, lavender, electric blue |
| Crumbwhisk | round cat-like | biscuit ears, fluffy cream tail, crumb paws | tail sway, playful hops, sit | cream, gold, orange |

## 5. Machine kit and states

Kit: dispenser, storage bin, recipe terminal, assembly chamber, mechanical arm, conveyor straight + corner, QC scanner, shipping terminal, upgrade console, pipes, modular walls, floor tiles, doors/windows, overhead lights, safety barriers, exterior sign.

Every interactive machine has one **status lamp** and matching motion:

| State | Lamp | Motion |
|---|---|---|
| Idle | soft blue `#3274D9` | slow breathing glow |
| Ready | yellow `#FFD447` | pulse + prompt visible |
| Processing | white/cyan chase lights | arms/rotors moving, steam puffs |
| Completed | green `#72E56C` | quick flash + chime |
| Blocked / Full | coral `#FF6B5A` | blink, gentle buzz |

Conveyors: arrow decals in flow direction, animated texture offset on belt (no physics).

## 6. UI style

Navy panels with rounded corners (`UICorner`), white text, yellow primary buttons, colored material chips. Font: one bold rounded display font + one readable body font from Roblox's built-in set. Icons: flat, thick outline, consistent 3/4 angle.

## 7. Asset pipeline (how art gets made)

1. **Reference sheet first:** 6 concept images (exterior, interior, creature lineup, assembler, HUD, recipe/collection UI). CEO approves.
2. Create one ForgeGUI **style** from the approved images; every later generation uses that `style_id`.
3. **3D:** build machines and creatures from Roblox Studio parts using the modular kit (decision D-02 may add ForgeGUI 3D for hero pieces).
4. **2D:** ForgeGUI `generation_gui` for icons, frames, buttons; `remove_background` / `asset_prepare` for alpha and sizing. Icons 256×256, panels ≤ 1024.
5. Register every asset in `ASSET_REGISTRY.md` before use. Approved assets are not regenerated.
