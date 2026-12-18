# Brainrot Factory: Asset Registry

Every asset is listed here before it is used. Never invent Roblox asset IDs: the `Roblox ID` column holds only IDs returned by Roblox or ForgeGUI.

Status values: `planned` → `concept` → `approved` → `in-game` (or `rejected`).

## Tool capabilities (verified 2026-12-18, free reads only, nothing generated)

**ForgeGUI MCP: connected.**
- Generation (paid): 2D images, GUI assets (icon/frame/panel/button, up to 6 per call), textured 3D models (GLB, optional reference images and style), 3D rigging + animation (provider rig, **not** Roblox R15), remesh, sound effects, music, background removal.
- Preparation (free, max 3 concurrent / 100 per day): GLB scale/pivot/orientation, image alpha + resize, skybox from 2:1 panorama, tiled PBR textures (color/normal/roughness/metalness), R15 character outfits.
- **Not available:** mesh-UV texture validation, Studio animation intake, animation retarget to R15, run-evidence upload.
- **Caveats:** GLB Studio import is marked *not verified* by ForgeGUI; skybox orientation in Studio *not verified*. We must test one import before relying on 3D generation.
- Styles: none yet (we create one from the approved reference sheet).
- Credit balance: not exposed by any tool; we log calls and ask the CEO to read the balance at forgegui.com.

**Roblox publishing via ForgeGUI:** one active personal Roblox account connection (OAuth, Model/Image/Audio). CEO to confirm it is the correct account. No publishing without approval.

**Roblox Studio MCP: not reachable from this session.** It runs locally on the CEO's PC with Studio open; no local MCP server is registered in the Claude desktop app yet. Setup: https://create.roblox.com/docs/studio/mcp

## Credit ledger

| Date | Request ID | Tool | Count | Purpose | Credits (if shown) | Approved by |
|---|---|---|---|---|---|---|
| – | – | – | 0 | No paid calls yet | 0 | – |

## Inventory (planned)

Source key: **S** = built from Studio parts, **F2** = ForgeGUI 2D, **F3** = ForgeGUI 3D (only if D-02 allows).

### Concept / reference (Milestone 0–2, needs budget approval)
| ID | Asset | Source | Status |
|---|---|---|---|
| concept-exterior | Factory exterior | F2 | planned |
| concept-interior | Factory interior | F2 | planned |
| concept-creatures | Creature lineup (6) | F2 | planned |
| concept-assembler | Assembly machine | F2 | planned |
| concept-hud | Main HUD | F2 | planned |
| concept-books | Recipe + collection UI | F2 | planned |

### Materials (5): `scrap`, `snack`, `slime`, `foam`, `spark`
Each needs: 3D model (S), icon (F2). Status: planned.

### Creatures (6): Toastopod, Gloopcake, Bubblebog, Crumbwhisk, Plugapod, Cloudini
Each needs: model (S or F3 per D-02), icon (F2), collection portrait (F2 or viewport). Toastopod + Gloopcake first (M1 placeholder, M2 final).

### Machine kit (S)
Dispenser, storage bin, recipe terminal, assembly chamber, mechanical arm, conveyor straight, conveyor corner, QC scanner, shipping terminal, upgrade console, pipes, modular walls, floor tiles, doors/windows, overhead lights, safety barriers, exterior sign.

### UI (F2 art + Roblox UI objects)
HUD frame, buttons (primary/secondary/close), panel frame, 5 material icons, 6 creature icons, coin icon, XP icon, notification toast frame, `???` silhouette slot.

### Audio (later, F audio or Roblox-licensed library only)
Assembler loop, pop/reveal, coin, upgrade, level-up, error buzz, conveyor hum, ambient music.

## Approved / in-game

None yet.
