# Create: Connected — port notes (slice 1: shear pin, 0.1.0)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, verification-before-completion; BeautifulRust/rust-best-practices

- **Class / tier (ledger):** `content` / `deep`. Slice 1 is the smallest
  faithful subset inside that tier: one coaxial connector block bound to the
  parent. No full-Create invention.
- **Approach (pin `docs/modpacks.md`):** agent port (behaviour, not
  carry-over): a content block declaration on a vanilla template + a pure
  `runtime.rs` connector rule + thin glue in `src/lib.rs`. Class copy capped
  at the gated subset below.
- **Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + mixins
  `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, Minecraft 26.3.
- **Registry id:** `createconnected` (NEW id; `mods/createconnected.toml`
  HTTP 404 re-verified 2026-12-16, no open PR — see gate log).
- **Wiring rule (owner correction 2026-12-16):** this addon binds to our
  exact parent id `create_reborn` (`ports/create_reborn`, landed slice-1
  surface only) — never upstream `create:` ids and never
  `createaddition`/`create_hypertube` ids. Missing parent surface is
  `blocked(parent-surface: create_reborn:<id>)`, precise per part.
- **Licence:** AGPL-3.0-or-later (rank 1 copyleft, publishable with source).
  Jar `ports/_shared/licence-cache/create_connected-1.3.4-mc1.21.1.jar`
  sha256 `3b270005503a0bad5912d20e58414e1e627cc394bb0bf34f9dd07c4bc2116ffe`;
  the jar carries no LICENSE file — `META-INF/neoforge.mods.toml` states
  `license="GNU Affero General Public License v3.0"` (quoted in the gate
  log); upstream repo LICENSE is the AGPL-3.0 text. Verdict: publishable
  under AGPL with this port's complete source (`LICENSE` ships in the port
  root). Assets are still regenerated clean-room style: every texture/model/
  lang byte comes from `tools/gen_assets.py`; provenance proof in
  `ports/_shared/evidence/createconnected/provenance.log`: 3 generated PNGs,
  **0 identical to any of the jar's 75 texture entries** (jar-derived asset
  byte count = 0).
- **Gates (before any scaffold build):** ledger row added, then
  `licence-gate.py createconnected` exit 0 ("dispatchable") and
  `dispatch-gate.py createconnected` exit 0 ("not on main: a first
  publication"). Exit 4 never fired. Full log:
  `ports/_shared/evidence/createconnected/gate-first.log`.
- **Author repo:** `gh repo view AdLf0208/createconnected` → repository does
  not exist. Tier G skipped (no-repo); hosted leg `blocked(no author repo)`;
  licensed local fallback used (bare `cargo horizon-mod` + released launcher
  0.2.110 `native-build`) and stated honestly. No repo was created.

## Upstream analysis (clean-room, inventory only)

Jar census (1.3.4-mc1.21.1, 2,007 entries): 109 blockstates, 107 item models,
276 recipes, 109 block loot tables, 75 texture entries, 406 classes.
Recipe classification by ingredient namespace: 36 recipes carry a direct
`create:` ingredient; recipes with only `minecraft:` ingredients: **zero**.
240 recipes have no direct `create:` ingredient, but almost all consume own
items whose base recipes need `create:` items (fan catalysts ←
`create:brass_ingot`; copycat palette ← `c:ingots/zinc`). Exactly **one**
recipe binds to the landed `create_reborn` surface
(`create:shaft|cogwheel|creative_motor`): `data/create/recipe/cutting/shaft.json`
— `create:cutting` (processing_time 200) cuts `create:shaft` to
`create_connected:shear_pin`. Blockstate facts: shear pin carries
`axis=x|y|z`; lang: "A single-use connector that breaks when the network is
overstressed."

## Slice 1 subset (gate-decided)

- `createconnected:shear_pin` — template `minecraft:iron_block`, custom
  `axis{x,y,z}` + `speed{rev,stop,fwd}` enums (mirroring the parent shaft
  declaration shape), per-axis collision shapes, in `mineable/pickaxe` tag
  (measured necessary at this pin: without it an iron pickaxe mines at hand
  speed — 301 ticks — and rolls no drop; with it 15 ticks and exactly 1).
- Connector rule (`src/runtime.rs::solve_pin`, pure + unit-tested): the pin
  carries the first coaxial kinetic neighbour's speed class (positive step
  first); perpendicular or absent neighbours ⇒ stop. Neighbours are read by
  block-state string from the landed parent ids `create_reborn:shaft`,
  `create_reborn:cogwheel`, `create_reborn:creative_motor` (motor axis from
  `facing`) and from other shear pins. Upstream `create:` ids are never
  matched (unit-tested).
- Glue: `block_changed` tracks pins per dimension; `level_tick_post`
  re-solves each pin from live neighbour states and writes `speed` via
  `set_block_property`; `/ccp speed <x> <y> <z>` replies the exact solved
  state + RPM and refuses non-pins by name.
- Deviations recorded: (1) no recipe ships (below); (2) speeds are
  recomputed from the world each pass, not persisted; (3) both-sides-disagree
  resolves first-wins (positive step) — slice simplification; (4) RPM
  magnitude (±32) mirrors the parent motor constant; the pin introduces no
  speed of its own.

## Parent-binding table (wiring correction applied)

| Upstream part | create_reborn binding | Verdict |
|---|---|---|
| shear_pin ← shaft (cutting) | `create_reborn:shaft` ingredient binds; connector behaviour binds parent speed states | LANDED (block + behaviour); recipe `blocked(parent-surface: create_reborn:mechanical_saw)` |
| shear_pin overstress snap | parent solver carries speed only, no stress/capacity | `blocked(parent-surface: create_reborn stress/overstress model)` |
| copycat palette (11) | stonecut from `c:ingots/zinc` | `blocked(parent-surface: create_reborn:zinc_ingot)`; copy appearance `blocked(parent-surface: create_reborn:copycat_panel)` |
| fan catalysts (≈60) | from `create:brass_ingot` + iron bars | `blocked(parent-surface: create_reborn:brass_ingot)` |
| brake | `create_reborn:shaft` binds | `blocked(parent-surface: create_reborn:andesite_casing)` |
| crank_wheel | `create_reborn:cogwheel` binds | `blocked(parent-surface: create_reborn:hand_crank)` |
| cross_connector / encased variants | `create_reborn:shaft` binds | `blocked(parent-surface: create_reborn:gearbox)` / `create_reborn:encased_chain_drive` |
| kinetics: gearboxes, clutches, packager/interface, vessels, silo, battery, dashboard, linked_* | casings/sheets/links/fluid tanks + kinetic network | `blocked(parent-surface: create_reborn:<casing/sheet/link/fluid-tank/kinetic-network>)` precise per recipe family in gate log |

## Coverage (jar family → status)

| Family (jar census) | Status |
|---|---|
| shear_pin (1 block, 1 loot table) | tested — place + coaxial mirror fwd/rev, perpendicular + disconnected controls stop, removal drains, `/ccp speed` exact readout + refusal, survival-break loot exactly 1 (e2e phases, see Verification) |
| shear_pin recipe (cutting/shaft) | `blocked(parent-surface: create_reborn:mechanical_saw)` — no saw/cutting machine in landed parent; a stonecutter substitution was considered and NOT taken in slice 1 (instant hand cut ≠ 200-tick kinetic saw) — orchestrator ruling candidate |
| shear_pin overstress snap | `blocked(parent-surface: create_reborn stress/overstress model)` |
| copycat palette (11 blocks, stonecutting from zinc tag) | `blocked(parent-surface: create_reborn:zinc_ingot)` |
| fan catalysts (≈60 blocks, filling/item-application conversions) | `blocked(parent-surface: create_reborn:brass_ingot)` |
| brake / crank_wheel / cross_connector / encased_* | `blocked(parent-surface: create_reborn:<andesite_casing|hand_crank|gearbox|encased_chain_drive>)` per table above |
| remaining kinetics (gearboxes, clutches, bridges, vessels, silo/vault, battery, dashboard, linked redstone, packager/interface kin) | `blocked(parent-surface: create_reborn:<specific id>)` per table above |
| remaining recipes/loot/lang (275 recipes, 108 blocks) | not ported — land family by family as the parent surface grows |

## Verification

Local fallback ladder (no author repo; bare `cargo horizon-mod` via PATH,
released launcher 0.2.110 `native-build`, logs in
`ports/_shared/evidence/createconnected/`):

- `cargo test --offline`: 11 passed (red first: the coaxial/rev/first-wins
  tests failed against the stub, plus a real `Axis::Z::contains` bug the red
  run caught; green after implementation).
- `cargo clippy --all-targets --offline -- -D warnings`: exit 0.
- `cargo horizon-mod build` + `check`: package 17,635 B, sha256
  `cf088c961005ac143ed65dcf9409d019603e85b488b457108a217b10d07d3f65`
  (byte-stable across two builds — package duty ×2).
- e2e default: PASS + `EXIT:0` — pin A mirrors `create_reborn:shaft`
  `speed=fwd` from −x; pin B mirrors `create_reborn:cogwheel` `speed=rev`
  from +x; perpendicular shaft control and disconnected pin stay/drain to
  stop; `/ccp speed` replies exactly
  `ccp_speed createconnected:shear_pin at 1 100 0 rpm=32 class=fwd` and
  refuses a non-pin by name; survival break with iron pickaxe drops exactly
  1 shear pin (break reply `drops:{createconnected:shear_pin:1}`, 15 ticks);
  removing the shaft drains pin A to stop. Parent blocks were loaded as a
  dev content root staged read-only from `ports/create_reborn`
  (data/assets under a plain content manifest; the parent `.hmod` file and
  its native folder both fail to register in a game that does not compile
  the parent in — measured, "Unknown block type 'create_reborn:shaft'").
- e2e SELFTEST=1: FAIL `EXIT:1` naming observed
  `createconnected:shear_pin[axis=x,speed=fwd]` against the inverted rev
  expectation.
- e2e control (EXPECT_MOD=0, shared-bin game): PASS — id unknown
  (`minecraft:air`), `/ccp` does not answer.
- Screenshot (same default run, offscreen): `shear-pin.png` 61,026 B
  sha256 `8752b5f3e9ca3310ed5c11ee975c5abe4c738a117e4595cef30735989bd410b0`,
  read-opened against the parsed assertions (viewport at the pin-B position
  after assertions; chat transcript with the `ccp_speed` lines visible);
  PNG deleted locally afterwards, never shipped. Parsed states remain the
  primary evidence.

## Next slice

Bind the next family to the parent as `create_reborn` grows: first candidate
once `create_reborn:andesite_casing` (or a casing family) lands — the
`brake` (shaft binds already, redstone/obsidian are vanilla), proven by
crafting it at a table from `create_reborn:shaft` + casing and asserting its
axis `powered` behaviour in game. In parallel, re-check the shear-pin recipe
the moment a `create_reborn:mechanical_saw` (or any cutting machine) lands,
and the overstress snap the moment the parent solver carries stress.
