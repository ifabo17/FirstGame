# Brainrot Factory

An original multiplayer Roblox factory sim where players build silly collectible creatures from recipes. Built by an AI studio (Claude as Project Manager, specialists in `.claude/agents/`) under CEO approval.

Start with [`CLAUDE.md`](CLAUDE.md). Design: [`GAME_DESIGN.md`](GAME_DESIGN.md) · Art: [`ART_GUIDE.md`](ART_GUIDE.md) · Code: [`ARCHITECTURE.md`](ARCHITECTURE.md) · Plan: [`ROADMAP.md`](ROADMAP.md) · Open questions: [`DECISIONS.md`](DECISIONS.md)

## Setting up Roblox Studio MCP (Windows, one time)

Follow Roblox's official guide: https://create.roblox.com/docs/studio/mcp

In short: open Roblox Studio, enable the Studio MCP server as the guide describes, connect it to the Claude desktop app (or Claude Code on this PC), restart Claude, and keep Studio open with the Brainrot Factory place loaded while Claude works.

## Play the Milestone 1 prototype

**Quickest:** open `BrainrotFactory-M1.rbxl` (sent in the project thread) in Roblox Studio and press **Play** (F5). Use **Test › Clients and Servers** with 2 players to try visiting.

**For saving progress:** Home › Game Settings › Security › turn on *Enable Studio Access to API Services* (requires the place to be published or saved to Roblox). Without it the game runs but warns that progress won't save.

**For live code sync (developers):** install [Rokit](https://github.com/rojo-rbx/rokit), run `rokit install` then `rojo serve` in this folder, and connect with the Rojo Studio plugin.
