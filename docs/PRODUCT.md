# Product: what WoWClearance is, and what it is not

The scope record. Read it before adding a feature, a panel or a setting.
It exists because AI tools make adding things cheap, and the cost lands on
the player: more to read, more to configure, more to slow the game down.

Lessons adapted from a 2026-12 r/wowaddons post on building addons with AI
(UI, performance, bloat, purpose). Only the parts that apply here are kept.

## The one sentence

> **Draft, owner to confirm:** WoWClearance sells and deletes your junk
> without ever touching what you would regret losing: worn and set gear,
> uncollected appearances, tradeable or refundable loot, unlearned recipes.

If you cannot say how a change serves that sentence, it does not belong in
the core addon.

The differentiator is **trust**, not speed or feature count. Other junk
sellers sell greys fast. This one is built so a player can leave it on and
never check what it sold. That is why the sell/keep decision is a pure,
tested function (`NS.Decision.sell`), why every new rule lands with a
fixture in `tests/test_decision.lua`, and why the SavedVariables gate
blocked release: a protection rule that silently resets breaks the promise.

The choice this forces (and that is the point): a player who wants
maximum speed with no safety checks is better served by another addon.
Do not trade a protection for speed.

## In scope

- Selling at vendors by rule (grey, rarity, item level, bind type, lists).
- Protecting items from those rules.
- Deleting and processing (open, disenchant, etc.) what cannot be sold.
- Repairs while selling.
- Telling the player what it did (Sold History, Stats - Personal).

## Not in scope (decided)

These were in the addon and were removed or moved out on purpose
(v0.9.0, owner's decision 2026-11-22). Do not bring them back without a
new decision:

- Fast Loot. A looting addon does that.
- Item levels on the character sheet, inspect and vendor window. Only
  bag item levels stay (they show what will sell).
- Server-wide stats and the realm chat channel.
- Loot tracking, gold per hour, top zones, guild stats: these live in the
  optional `WoWClearance_Loot` module, off-able, and the core must work
  without it.
- Restyling its own windows. The player's skin addon does that.

General rule: a feature that does not sell, keep, delete or process an
item goes in the Loot module or nowhere.

## Feature requests

A request is not a reason. Before adding one, answer:

1. Which part of the one sentence does it serve?
2. Is it already done by Blizzard's UI or by a common addon the player
   likely has? If yes, no.
3. Can it be an existing setting's new value instead of a new setting?
4. What does it cost a new player who never wanted it? (One more box on a
   panel is a cost.)

Saying no to a repeated request is fine when the answer to 1 is "none".
Record the decision here so the next agent does not re-open it.

## UI rules

- **Native look.** Use Blizzard templates, atlases and fonts. No custom
  pill buttons, no house colour scheme. Check `wow_ui_template_search` /
  `wow_atlas_search` (flavor `forever`) before building a widget.
- **Cut before shipping.** Review every generated panel and remove what is
  not needed. Target: drop about 1 in 5 elements on the first pass. A label,
  a divider, a help line and a checkbox all count.
- **Fresh-eyes test.** Before a release that changes a panel, have
  someone who has never seen it (or play as a new character) open `/wc` and
  do one task without reading Help. Note where they hesitate. Fix that.
- Player-facing text rules are in [../CLAUDE.md](../CLAUDE.md) (brief,
  plain verbs, no jargon). They apply here too.

## Performance: measure, do not assume

"I see no lag" is not a measurement. Run these in game, before and after
any change to an event handler, a scanner or a panel, and paste the output
into the work. Each fits the 255-character `/run` limit. Verified present on
Forever (`C_AddOnProfiler`, used by Blizzard's own AddOn list).

Shortest route: `/wc perf` prints all of the numbers below for
WoWClearance and the Loot module, plus all addons against the game, in
one go. The `/run` lines stay here for a build that predates it.

Per addon (swap the name for `WoWClearance_Loot`):

```
/run local M,n=Enum.AddOnProfilerMetric,"WoWClearance" for _,k in ipairs({"RecentAverageTime","SessionAverageTime","PeakTime","CountTimeOver5Ms"}) do print(k,C_AddOnProfiler.GetAddOnMetric(n,M[k])) end
```

- `RecentAverageTime`: ms per frame over the last few seconds.
- `SessionAverageTime`: ms per frame since login.
- `PeakTime`: the worst single frame. This is what the player feels as a
  stutter.
- `CountTimeOver5Ms`: frames that cost over 5 ms (also 1, 10, 50, 100).

All addons against the game:

```
/run local M=Enum.AddOnProfilerMetric.RecentAverageTime print("addons",C_AddOnProfiler.GetOverallMetric(M),"game",C_AddOnProfiler.GetApplicationMetric(M))
```

Memory (run twice, a minute apart, standing still; a steady climb means
garbage every frame):

```
/run UpdateAddOnMemoryUsage() for _,n in ipairs({"WoWClearance","WoWClearance_Loot"}) do print(n,format("%.1f KB",GetAddOnMemoryUsage(n))) end
```

FPS: Ctrl+R, or `/run print(GetFramerate(), GetNetStats())`.

WoWClearance's own tool is `/wc spike`: the worst frames WoWClearance was
part of, and its share of each. Use it to find which phase is slow; use the
profiler above to see whether it matters next to the game.

Moments worth measuring, since they are where this addon does work:
login, opening bags, a full-bag vendor run (Fast and Turbo Mode), looting
in a busy farm, and opening each panel for the first time.

## Shipping rules for new settings

Adapted from the EllesmereUI contribution rules (also a Forever addon).

- **Zero cost unless enabled.** A setting the player never turns on costs
  nothing: no events registered, no hooks doing work, no OnUpdate, no
  ticker. Create frames inert; register events only while the feature is on.
- **No behaviour change without opt-in.** A new setting added in an update
  defaults OFF. Only real bug fixes change behaviour for everyone. (WC's
  install defaults, such as selling greys, are the addon's purpose and are
  not affected by this rule.)
- **Low cost when enabled.** Event-driven, never OnUpdate polling; no
  per-call table allocation in hot paths.

## Taint and safety rules

Same source. Each rule with WoWClearance's status as of 2026-12-05
(static check; nothing here is measured in game).

| Rule | Status |
| --- | --- |
| Never automate a decision the security model reserves for the player | **Holds.** Deleting runs only inside a key or button press, and the player answers the game's delete popup (`WoWClearance_Events.lua` `executeBagSlotDelete`, WC-TRAP, porting lesson 16). Keep it that way. |
| Never replace a Blizzard function or method | **Two exceptions.** (1) `ChatFrameUtil.InsertLink` is replaced to send shift-clicked links into WC's ID box (`WoWClearance_Events.lua` near line 2280, WC-TRAP: a hook cannot stop the link also going to chat). Every shift-click in the game runs through WC's code. Worth an in-game test of a `hooksecurefunc` version: when WC's box has focus and no chat box is open, Blizzard's function inserts nothing, so a post-hook may be enough. (2) `SetItemRef` is replaced in `WoWClearance_Comms.lua`, but only when `LinkUtil.RegisterLinkHandler` is missing; it exists on Forever, so that branch never runs and can be deleted. |
| Never write to anything Blizzard owns | **Minor.** WC sets its own fields (`__WC_annotated`, `__WC_cache`, `__WC_clearHooked`) on Blizzard tooltips (`WoWClearance_Tooltip.lua`), adds its own keys to `StaticPopupDialogs`, and inserts two frames into `UISpecialFrames`. All common practice; the tooltip fields are the ones to move into a WC-owned weak table if taint ever traces back here. |
| Avoid calling Blizzard Lua that stores state | **Used:** `StaticPopup_Show` (about 10 confirm dialogs), `OpenAllBags`, `HideUIPanel(SettingsPanel)`. Dropdowns already avoid `UIDropDownMenu` / `Menu` (WC-TRAP in `WoWClearance_PanelWidgets.lua`). If a taint report ever names StaticPopup, replace WC's confirms with its own frame. |
| Guard Show / Hide / SetPoint / SetSize / SetParent / SetAttribute on protected frames with `InCombatLockdown()` | **Mostly n/a.** WC's frames are not protected. 15 guards exist where WC uses items or touches the minimap. Re-check when touching any Blizzard frame. |
| Check `IsForbidden()` before touching a tooltip or a frame you do not own | **Missing.** The tooltip post-call (`WC_AnnotateTooltip`) reads and writes fields and hooks scripts on whatever tooltip it gets, with no `IsForbidden()` check. One-line fix at the top of that function. |
| No `COMBAT_LOG_EVENT(_UNFILTERED)` | **Holds.** Not registered anywhere. |
| Never guess an API signature or whether it is secret | **Process exists:** the `wow` MCP rules in [../CLAUDE.md](../CLAUDE.md) and porting lesson 15. |
| Test under restrictions before shipping | Test in combat, in an instance and with the tooltip on secure UI (shop, edit mode) before a release that touches hooks or frames. |

## Learning resources

For a human learning addon code (not as API references for this client):

- [Programming in Lua, first edition](https://www.lua.org/pil/contents.html):
  free, and still the best start. It covers Lua 5.0; WoW runs 5.1, and the
  differences are small (varargs use `...`, modules).
- [wowprogramming.com](https://wowprogramming.com/): good for how addons are
  put together (frames, events, XML). Its API pages are 3.x to 5.x era.
- WowWiki (wikia) is frozen and out of date. Its successor is
  [warcraft.wiki.gg](https://warcraft.wiki.gg/).

For this client, the source of truth is Blizzard's shipped UI source and
generated API docs for Forever (the `wow` MCP tools with `flavor:
"forever"`), not any guide. An old guide's API is often wrong here: Forever
is a Mainline 12.x client.
