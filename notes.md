# Create: Connected — port notes (slices 1–2: shear pin over the parent kinetic set, 0.1.1)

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
| brake | `create_reborn:shaft` and `create_reborn:andesite_casing` both bind | `blocked(parent-surface: create_reborn stress consumer/overstress model)` (re-derived 2026-12-18: the casing landed, but the brake's whole mechanic is producing stress that halts the network and the parent solver has speed only) |
| crank_wheel / large_crank_wheel | `create_reborn:hand_crank` + `create_reborn:cogwheel`/`large_cogwheel` bind; a turned wheel drives a coaxial pin | LANDED (slice 3): both blocks, both recipes, the turn window and loot; `facing` carried in slice 5; `waterlogged` carried in slice 7 (placement, bucket pair, removal leaves water) |
| cross_connector + the gearbox derivatives | `create_reborn:gearbox`, `shaft`, `cogwheel`, `large_cogwheel`, `andesite_casing`, `brass_casing` and `clutch` all bind | LANDED (slice 9): cross_connector, parallel_gearbox, six_way_gearbox and kinetic_bridge (+ its destination block), four recipes, the junction rules and the bridge pair lifecycle; slice 11: the encased cross connector variants with the casing interaction (the parent's casing and wrench items bind); slice 15: the wrench turns the pillar gearboxes' axis too (the parent's wrench item) |
| kinetics: gearboxes, clutches, packager/interface, vessels, silo, battery, dashboard, linked_* | casings/sheets/links/fluid tanks + kinetic network | `blocked(parent-surface: create_reborn:<casing/sheet/link/fluid-tank/kinetic-network>)` precise per recipe family in gate log |

## Coverage (jar family → status)

| Family (jar census) | Status |
|---|---|
| shear_pin (1 block, 1 loot table) | tested — place + coaxial mirror fwd/rev, perpendicular + disconnected controls stop, removal drains, `/ccp speed` exact readout + refusal, survival-break loot exactly 1 (e2e phases, see Verification) |
| shear_pin recipe (cutting/shaft) | `blocked(parent-surface: create_reborn:mechanical_saw)` — re-derived 2026-12-22 at parent 0.1.37: the saw is landed, but its sawing table is compiled from the parent's jar (`src/runtime/sawing.rs`, `sawing_for` a static lookup) and the parent registers no recipe type (`register_recipe_type` 0 hits), so an addon cannot add a cutting recipe and the pin can never be an output; a stonecutter substitution was considered and NOT taken in slice 1 (instant hand cut ≠ 200-tick kinetic saw) |
| shear_pin overstress snap | `blocked(parent-surface: create_reborn stress/overstress model)` |
| copycat palette (11 blocks, stonecutting from zinc tag) | `blocked(parent-surface: create_reborn:zinc_ingot)` |
| fan catalysts (≈60 blocks, filling/item-application conversions) | `blocked(parent-surface: create_reborn:brass_ingot)` |
| kinetic-set binding (30 landed parent kinetic nodes: 16 axial + 10 facing + 3 belt/chain runs + 1 fixed-y) | tested — in game (run 50213841527): pin mirrors gearbox/clutch/speedometer/belt, water-wheel filler control stops, perpendicular/disconnected controls stop; slice 8 (run 50787612859): mechanical_saw facing east -> pin `[axis=x,speed=fwd]` with `/ccp speed` exact `rpm=32 class=fwd`, crushing_wheel `[axis=x,speed=rev]` -> pin rev, millstone `[speed=fwd]` -> pin above `[axis=y,speed=fwd]`, water-wheel filler control still stop |
| brake | `blocked(parent-surface: create_reborn stress consumer/overstress model)` per table above — re-derived 2026-12-22 at parent 0.1.37: `grep -rn brake ports/create_reborn/{src,data}` = 0 hits, `stress_impact|StressImpact|consumer|overstress` = 2 hits (both comments: `src/runtime.rs`, `src/lib.rs`), the `Kind` enum has no consumer variant |
| cross_connector (1 block, 1 recipe, 1 loot) | tested (slice 9) — crafted in a real table from `gearbox` + 4 `shaft` (result id/count, ingredients consumed), placed as an item reading `[axis=x]` from the look, forwards a perpendicular connection (`shaft[fwd]` -> pin `fwd`, `/ccp` exact rpm=32), isolates its axis face |
| parallel_gearbox (1 block, 1 recipe, 1 loot) | tested (slice 9) — crafted shapeless from `gearbox` + `large_cogwheel`, relays inverted across its shaft faces, no connection on its axis face; slice 10: relays laterally between its shaft faces with upstream's axis-direction sign; slice 14: a sneak wrench destroys it and gives its drop to a survival player (0 -> 1), while a non-sneak click leaves it and its relay |
| six_way_gearbox (1 block, 1 recipe, 1 loot) | tested (slice 9) — crafted shaped (4 cogwheel + 2 large cogwheel + 1 andesite casing), relays inverted on a side face and on its axis face; slice 10: relays laterally between any two of its six faces (south in, west out; in game), the 0.5x/2x magnitude is not modelled (the pin carries a speed class, not an rpm); slice 14: a sneak wrench removes it with no drops for a creative player (0 -> 0) |
| kinetic_bridge + destination (2 blocks, 1 recipe, 2 loot) | tested (slice 9) — crafted shaped (2 brass casing + clutch + 2 shaft), the source makes its destination `[facing=east]`, the pair forwards the back shaft through, a side face does not relay, removing either half removes the other, breaking the destination takes the source; slice 14: a sneak wrench on the destination retargets and destroys the source (one kinetic bridge in the inventory, both halves gone); slice 18: a blocked destination position destroys the source with its drop (inventory 0 -> 1, upstream `destroyBlock(pos, true)`) while a free front keeps the source, makes its destination and drops nothing; slice 19: a destination half facing elsewhere is a blocked front (whole-state comparison, never corrected in place) — the source is destroyed with exactly one `kinetic_bridge` drop and the wrong-facing destination removes itself without a second drop, while the correct `[facing=east]` destination differential keeps both halves and the count unchanged |
| encased cross connector variants (andesite/brass) | tested (slice 11) — a casing click on `cross_connector[axis=y]` reads `andesite_encased_cross_connector[axis=y]` / `brass_encased_cross_connector[axis=y]` (axis kept, one casing consumed), the encased cross forwards the same pin class and isolates its axis face, its loot drops the plain cross, a sneak wrench click strips it back (e2e phase, see Verification) |
| wrench turn on the cross family (plain + encased, upstream `IWrenchable`) | tested (slice 12) — a non-sneak wrench click turns `axis` 90 degrees around the clicked face (east click: y -> z, then z -> y), a click on the block's own axis keeps it, the turned cross forwards the y shaft it isolated before, the same click with a stick turns nothing, the encased variant turns with its id kept and a sneak wrench still strips it; slice 13: a sneak wrench click on the plain cross destroys it and gives its drop to a survival player (inventory 0 -> 1), a creative player gets none (0 -> 0), and the non-sneak click on the same block still turns it instead; slice 14: the sneak-wrench destroy extends to the parallel/six-way gearboxes and both bridge halves (survival parallel 0 -> 1, creative six-way 0 -> 0, a non-sneak click leaves the gearbox and its relay, the bridge destination retargets its source); slice 15: the turn extends to the pillar gearboxes — an east click turns `parallel_gearbox[axis=y]` to `axis=z` and its pin above goes stop -> rev through the now-shaft up face, a second click turns it back (pin drains), an own-axis click and a stick click keep `axis=y`, and `six_way_gearbox[axis=z]` clicked up reads `axis=x` |
| vertical parallel/six-way item variants | not ported — item model shapes only (the gearbox blocks themselves are carried); no behaviour is attached to them |
| inverted_clutch (1 block, 1 loot table, 2 conversion recipes) | tested (slice 21) — both 2x2 conversion recipes crafted from `create_reborn:clutch` and back with ingredients consumed, redstone lever drives `powered=true` and the pin reads `[axis=x,speed=fwd]` with exact `/ccp` `rpm=32 class=fwd`, lever off drains to `stop`, opposite parent-clutch differential (`powered=false` passes `fwd`, `powered=true` stops), survival pickaxe break drops exactly 1 |
| remaining kinetics (centrifugal/freewheel/overstress clutches beyond the parent's, vessels, silo/vault, battery, dashboard, linked redstone, packager/interface kin) | `blocked(parent-surface: create_reborn:<specific id>)` per table above |
| crank_wheel / large_crank_wheel (2 blocks, 2 recipes, 2 loot tables) | tested — survival-grid craft x2 with ingredients consumed, place + readback, handle side and axis derived at placement (east face -> `[axis=x,facing=east]`, floor -> `[axis=y,facing=up]`), a neighbouring `cogwheel[axis=y]` prefers y (west look -> `[axis=y,facing=up]`) while sneaking keeps the clicked face, turned wheel drives its coaxial pin `fwd` with `/ccp` exact `rpm=32`, un-clicked control stays `stop`, release drains, second use re-arms, pickaxe loot exactly 1 (e2e phases, see Verification); slice 7: placed into water `waterlogged=true` vs dry `false`, empty bucket drains to `waterlogged=false` + 1 water bucket, water bucket fills to `true` + 0 water buckets, a removed waterlogged wheel leaves `minecraft:water` |
| remaining kinetics (gearboxes beyond the derivatives, clutches, vessels, silo/vault, battery, dashboard, linked redstone, packager/interface kin) | `blocked(parent-surface: create_reborn:<specific id>)` per table above |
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

## Slice 2 (0.1.1): the parent's whole landed kinetic set + required re-cut

Skills: superpowers/using-superpowers, writing-plans, test-driven-development,
systematic-debugging, verification-before-completion;
BeautifulRust/rust-best-practices

- **Gate (2026-12-18):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an
  Update, never an Add`). Registry `main` head: `mods/createconnected.toml`
  carries one `[[versions]]` record, `0.1.0`, sha256 `cf088c96…d3f65`; no open
  `submit/createconnected-*` PR → next version `0.1.1`. Gate log:
  `ports/_shared/evidence/createconnected-topup/gate-topup.log`.
- **The three Next-slice items stay blocked** (re-derived at the gate):
  - brake → `blocked(parent-surface: create_reborn stress consumer/overstress
    model)`. The upstream brake's only mechanic is stress: the jar recipe is
    `create:andesite_casing + create:shaft + redstone + obsidian -> 1 brake`
    (crafting_shapeless) and its lang summary is "A device that produces
    _immense stress_ when powered, halting the network by _overstressing_
    it." The parent has `shaft` and `andesite_casing`, but no stress consumer:
    `ports/create_reborn/src/runtime.rs:441` "Stress *impact* is not modelled
    (no landed consumer takes stress)" and its `Kind` list has no consumer.
    An inert brake block is refused by the add-on rule.
  - shear-pin cutting recipe → `blocked(parent-surface:
    create_reborn:mechanical_saw)`; `grep -rn mechanical_saw
    ports/create_reborn/{src,data}` = 0 hits, and no cutting machine exists.
  - overstress snap → `blocked(parent-surface: create_reborn stress model)`.
- **What the parent's growth does enable:** `create_reborn` 0.1.18 has **23**
  landed kinetic nodes: 15 axial (`axis` state), 5 dispenser-template
  (`facing` state: motor, hand crank, water wheel, speedometer, stressometer)
  and 3 belt/chain runs. Slice 1 bound only 3 of them. This slice mirrors the
  parent's own reading for all 23 (`ports/create_reborn/src/lib.rs`
  `parse_state`): `axis` for axial nodes and for belt/chain runs (the parent
  carries speed along the run into a shaft at its end,
  `ports/create_reborn/src/runtime.rs:333-352`), `facing` for the
  dispenser-template nodes, and the 3x3 water-wheel frame filler
  (`extension=true`) excluded exactly as the parent excludes it.
- **Red first (hosted):** run 50199801624 on the branch bytes: fmt `EXIT:0`,
  unit `EXIT:101` — 12 tests, 11 passed, exactly
  `runtime::tests::the_pin_binds_every_landed_parent_kinetic_block` failed
  (`create_reborn:large_cogwheel` read `None`, expected `Some(Y)`); the e2e job
  was skipped by `needs: ladder`.
- **Corrected after the red run (test expectations, not the implementation):**
  the facing loop passed `west` as the `axis` argument, and the belt row still
  expected an exclusion. Both corrected in the green commit with the parent's
  own reading quoted above.
- **Required re-cut (why 0.1.1 even without the new family):**
  `verify-sdk-package.py` on the delivered 0.1.0 archive: `FAIL package
  matches the tree  differs: README.md`, `FAIL no packed Cargo.lock  19
  entries`, `FAIL tests  0 passed, 0 failed (gate-first.log)`. The 0.1.0
  archive predated the README and packed a lock the registry R10 refuses; a
  re-cut cannot reuse the published 0.1.0 bytes.
- **Green (hosted, GitHub Actions):** run 50213841527
  (`https://github.com/AdLf0208/createconnected/actions/runs/50213841527`,
  branch `test/github-actions-createconnected` @ `d961dff`): fmt `EXIT:0`;
  unit `test result: ok. 16 passed; 0 failed` `EXIT:0`; clippy 0 warnings
  `EXIT:0`; package x2 byte-identical (16,354 B, sha256 `35e445ea…fd04`),
  check `EXIT:0`, fits `EXIT:0` (`7ec3f5b  made for`); e2e `PASS` + `EXIT:0`;
  inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:shear_pin[axis=x,speed=fwd]`.
- **In game (same default leg):** pin mirrors
  `gearbox[axis=x,speed=rev]`, `clutch[axis=x,powered=false,speed=fwd]`,
  `speedometer[facing=west,speed=rev]` and `belt[axis=x,speed=fwd]`; the
  water-wheel filler (`extension=true`) control stays `stop` (differential:
  same geometry and axis, only the id differs). Pin A/B, the perpendicular and
  disconnected controls, the `/ccp speed` exact readout + refusal, the
  survival loot (exactly 1 pin) and the removal drain all still pass. Parent
  content was staged from `AdLf0208/create_reborn`
  `test/github-actions-create_reborn` @ `415e9d6` (hosted runners have no
  sibling port trees; the harness clones it, a local run keeps using the tree).
- **Delivered:** `createconnected.hmod` 16,354 B sha256
  `35e445ea11fcb168527c258df75f3b36f97867940b6df8296d9328b62792fd04`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50213841527`.

Visual: screenshots read-open 1 frame(s), sha256 0fc46727e877fbfe22cf74044d5065824577c83b4be08664112753b7cafbfe53, verdict recorded, PNGs deleted

The frame (End, dragon bar) shows the chat transcript with
`ccp_speed createconnected:shear_pin at 1 100 0 rpm=32 class=fwd`, the refused
`ccp speed 0 100 15`, the survival pickaxe grant and the 0,100,0 block removal;
the hotbar carries the iron pickaxe and the looted shear pin. It agrees with
the parsed assertions and contradicts none.

CI: backend=github (ROUTE_DECISION backend=sengi kind=full run=50203500973 was superseded; push-triggered GitHub-hosted run 50213841527 on ubuntu-24.04); single backend: no other backend ran the slice (the Sengi dispatch stayed queued 75 min and was cancelled)

## Next slice

Re-check the blocked kinetic families at the next `create_reborn` pin: the
brake/overstress rows and the shear-pin cutting recipe. Gap lines:
`blocked(parent-surface: create_reborn stress consumer/overstress model)` and
`blocked(parent-surface: create_reborn:mechanical_saw)`. At this pin the
parent tree has 0 hits for `mechanical_saw` and `brake`, and
`ports/create_reborn/src/runtime.rs:447` says stress impact is not modelled,
so this slice landed the crank family instead. It fits `deep` as a
re-verification slice. If the parent ships the saw, the in-game assertion is:
craft `createconnected:shear_pin` by cutting a `create_reborn:shaft` on the
parent's mechanical saw and assert the result id/count with the shaft
consumed. If it ships a stress consumer, place the brake beside a driven
shaft, power it, and assert the network's parsed speed falls to `stop`. If the
surface is still absent, the deliverable is the exact grep evidence and the
rows stay blocked. The workable alternative is the crank's handle side
(upstream `facing`, not carried here): carry it, derive it at placement, and
assert both faces read back with `ctl block`.


## Slice 3 (0.1.2): the crank family

Skills: superpowers/using-superpowers, writing-plans, test-driven-development,
systematic-debugging, verification-before-completion;
BeautifulRust/rust-best-practices

- **Gate (2026-12-18):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: `mods/createconnected.toml` carries
  0.1.1 (sha256 `35e445ea…fd04`) and 0.1.0; no open `submit/createconnected-*`
  PR -> next version `0.1.2`.
- **Jar census (re-derived at the gate):** `create_connected-1.3.4-mc1.21.1.jar`
  (sha256 `3b270005…`): the crankwheel package (11 classes + the ponder scene),
  both blockstates (`axis` x `facing` x `waterlogged`), block and item models,
  both loot tables, both crafting recipes (shapeless `create:hand_crank` +
  `create:cogwheel` / `create:large_cogwheel`) and two advancements.
- **Wiring:** the recipes bind to our parent ids (`create_reborn:hand_crank` +
  `create_reborn:cogwheel`/`large_cogwheel`), never upstream `create:`.
- **Carried:** both blocks (`template minecraft:iron_block`, our `axis` +
  `speed` properties, 9 blockstate variants each, regenerated models/textures,
  lang), both loot tables, both recipes, the creative tab and the pickaxe tag.
- **Not carried:** `facing` (handle side, visual-only; the port's click works on
  any face) and `waterlogged` (the shear pin precedent: jar-visual/fluid
  properties are not modelled); the jar's `create_connected:feature_enabled`
  recipe conditions (the family is always on in the port); ponder scene;
  advancements.
- **Rule (runtime.rs, unit-tested):** `CRANK_WHEELS`, `CRANK_TICKS = 100`,
  `is_crank_wheel`, `crank_speed(remaining)` (fwd while the window runs, stop at
  0), `tick_window` (one tick of the window, `None` at expiry).
- **Glue:** `right_click_block` arms a 100-tick window and writes `speed=fwd`;
  `level_tick_post` ticks windows down, writes `speed=stop` at expiry and
  re-solves pins; a crank is axis-kinetic for the pin solver; `block_changed`
  forgets a broken crank's window. The window is in memory and is kept across
  an epoch change so it still drains after a reload.
- **Red (hosted, GitHub Actions):** run **50286039635** on the branch bytes with
  the three rules as placeholders: fmt `EXIT:0`; unit `EXIT:101` - 20 tests,
  16 passed, exactly the four new tests failed
  (`runtime::tests::a_turned_crank_wheel_carries_forward_and_an_idle_one_stops`,
  `runtime::tests::both_crank_wheels_are_recognised_and_other_blocks_are_not`,
  `runtime::tests::the_turn_window_ticks_down_and_expires`,
  `tests::a_crank_wheel_state_parses_as_a_kinetic_neighbour`); e2e skipped by
  the `needs: ladder` gate. Two earlier attempts (50282872700, 50284271856)
  failed at `fmt --check` only (hand formatting); their rustfmt diffs were
  applied verbatim.
- **Green (hosted, GitHub Actions):** run **50292297127** (branch
  `test/github-actions-createconnected` @ `044d739`): fmt `EXIT:0`; unit
  `test result: ok. 20 passed; 0 failed` `EXIT:0`; clippy 0 warnings
  `EXIT:0`; package x2 byte-identical (24,081 B, sha256
  `8e5b892800f40f5c0731b1551118cbf3af4918b04511c2c71d49d30f5586b7aa`),
  check `EXIT:0`, fits `EXIT:0` (`7ec3f5b`); e2e `PASS` + `EXIT:0`; inverted
  `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:shear_pin[axis=x,speed=fwd]` against the inverted rev.
- **In game (same default leg):** both recipes crafted in the survival 2x2
  grid from the parent items (`hand_crank + cogwheel -> crank_wheel`,
  `hand_crank + large_cogwheel -> large_crank_wheel`; result slot ids/counts
  asserted and every ingredient consumed); the crafted small crank placed as
  an item and read back `[axis=y,speed=stop]`; a turned `crank_wheel[axis=x]`
  drove its coaxial pin to `shear_pin[axis=x,speed=fwd]` and
  `/ccp speed` replied exactly
  `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`; the
  un-clicked control crank left its pin `stop`; the turned `large_crank_wheel`
  drove its pin `fwd`; after 140 ticks both windows expired and both pins
  drained to `stop`; a second use re-armed; survival pickaxe loot returned
  exactly 1 crank wheel.
- **Delivered:** `createconnected.hmod` 24,081 B sha256
  `8e5b892800f40f5c0731b1551118cbf3af4918b04511c2c71d49d30f5586b7aa`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50292297127`.

Visual: screenshots read-open 2 frame(s), sha256 9661abfbd7fd3ba3ed99cbe2914f00f6bce43714cd5f2b935f397be8c8a1d1fd, e869f64f8d4226c0eb1188bab61a0d5679aa8e8908185bb267244078f29b9dfc, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the wheel block at the turned
crank with the chat transcript `ccp_speed createconnected:shear_pin at 1 100
50 rpm=32 class=fwd` and the slice-3 setblock lines; `shear-pin.png` shows the
loot phase transcript (survival, pickaxe granted, block removed at 0,100,0)
with the pickaxe and looted pin in the hotbar. Both agree with the parsed
assertions and contradict none.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, forced by GHSLICE_BACKEND=github after the sengi dispatch 50272033930 stayed queued 57 min and was cancelled; red 50286039635 and green 50292297127 ran GitHub-hosted); single backend: no other backend ran

## Slice 4 (re-check only; 0.1.2 delivered, no bump): brake/overstress + shear-pin cutting at create_reborn 0.1.19

Skills: superpowers/using-superpowers, writing-plans, verification-before-completion; BeautifulRust/none (no Rust change)

- **Gate (2026-12-18):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.2 (sha256 `8e5b8928…b7aa`), 0.1.1,
  0.1.0; PR #2913 (`submit/createconnected-0.1.2`) is **MERGED**
  (2026-12-18T12:33:06Z) and no `submit/createconnected-*` PR is open -> next
  unused version would be **0.1.3** (not used: no product change this slice).
- **Delivered package at the gate:** `createconnected.hmod` 24,081 B sha256
  `8e5b892800f40f5c0731b1551118cbf3af4918b04511c2c71d49d30f5586b7aa`
  (unchanged; matches `main`'s 0.1.2 record and the manifest 0.1.2).
- **Jar census re-derived** (`create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`): the brake is a real machine (`BrakeBlock` +
  `BrakeBlockEntity`), its recipe is shapeless
  `create:andesite_casing + create:shaft + redstone + obsidian -> 1 brake`
  and its lang summary is "A device that produces _immense stress_ when
  powered, halting the network by _overstressing_ it."; the shear pin's only
  recipe is `create:cutting` (200 ticks) `create:shaft -> shear_pin`.
- **Parent surface re-check** (`ports/create_reborn` 0.1.19, read-only):
  `grep -rn mechanical_saw ports/create_reborn/src ports/create_reborn/data`
  -> 0 hits (exit 1);
  `grep -rn "stress_impact\|StressImpact\|consumer\|overstress" …` -> 2 hits,
  both comments: `src/runtime.rs:452` "Stress *impact* is not modelled (no
  landed consumer takes stress)" and `src/lib.rs:945` "no landed consumer
  takes stress, so used is 0";
  `grep -rn brake …` -> 0 hits; `grep -rn cutting …` -> 0 hits; the `Kind`
  enum has no saw/brake/consumer variant. The parent's own next slice is the
  machines family (`saw`, `press`, `mixer`), not landed.
- **Coverage re-check (same three rows, fresh evidence):**

  | Family | Status at parent 0.1.19 (2026-12-18) |
  |---|---|
  | brake | `blocked(parent-surface: create_reborn stress consumer/overstress model)` — the brake's only mechanic is producing stress that halts the network; the parent models capacity, never impact |
  | shear_pin overstress snap | `blocked(parent-surface: create_reborn stress model)` — same missing consumer |
  | shear_pin cutting recipe | `blocked(parent-surface: create_reborn:mechanical_saw)` — no saw or cutting machine exists in the parent |

- **Verdict:** no bump and no hosted run: an inert brake or an invented
  cutting machine is refused by the add-on rule, so the slice is
  evidence-only. Route dry-run at the gate read `ROUTE_BACKEND=groundbox`
  (`GH_ACTIVE_JOBS=45` >= limit 20).
- **Evidence log:** `ports/_shared/evidence/createconnected-topup/gate-recheck-0.1.19.log`.

Visual: headless (no in-game leg ran this slice: pin-gated blocked re-verification with no product change, so there was no frame to capture), no frames, no visual claim

CI: backend=none (no CI dispatch: pin-gated blocked re-verification with no product change and no in-game assertion to run; route dry-run read ROUTE_BACKEND=groundbox at GH_ACTIVE_JOBS=45 >= limit 20); single backend: no other backend tried

### Changelog

None: evidence-only. No package byte changed; 0.1.2 stays delivered and the
three rows keep their exact `blocked(...)` symbols.

## Slice 5 (0.1.3): the crank handle side (facing)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development,
systematic-debugging, verification-before-completion;
BeautifulRust/rust-best-practices

- **Gate (2026-12-18):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.2 (sha256 `8e5b8928…b7aa`), 0.1.1,
  0.1.0; no open `submit/createconnected-*` PR -> next version `0.1.3`.
  Delivered package at the gate: 24,081 B sha256 `8e5b8928…`, matching main's
  0.1.2 record and the manifest. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice5.log`.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…`: the crankwheel package (11 classes + ponder scene), both
  blockstates enumerate `axis` x `facing`(6) x `waterlogged`, block + handle +
  item models, both loot tables, both crafting recipes and two advancements.
- **Upstream rule read from the public repo** (`CrankWheelBlock
  .getStateForPlacement`): with no preferred cogwheel neighbour (or sneaking),
  `FACING = clickedFace` and `AXIS = clickedFace.getAxis()`; a neighbouring
  `ICogWheel` whose rotation axis differs from the side prefers that axis, and
  then `FACING = fromAxisAndDirection(preferred.axis, nearestLookingDirection
  .opposite.axisDirection)`, `AXIS = FACING.axis`. The port carries the clicked-
  face branch as this slice's rule; the cogwheel-preferred snap is **not
  carried** (it needs a neighbour scan and an in-game cogwheel differential no
  row of this slice asserts) and `waterlogged` stays not carried (slice 3).
- **Rule (runtime.rs, unit-tested):** `axis_of(direction)`, `Axis::state()`,
  `placement_shape(clicked) -> (Axis, facing)`; the tests assert all six faces
  and that the handle side always lies along the wheel's axis.
- **Glue:** a `CrankPlacement` `BlockPart` attached to both crank blocks
  (`register` -> `r.block_part(key, part)`); its `state_for_placement` writes
  `facing` and `axis` onto the block's default state. The mod-level `Hooks`
  trait has no `state_for_placement` (measured: `E0407 not a member of trait
  Hooks`), so the part is the API here.
- **Content:** `facing` enum (down/up/north/south/west/east, vanilla order) on
  both wheels, default `north`; 54 blockstate variants per wheel generated by
  `tools/gen_assets.py` (`--check` clean), rotation keyed by facing as
  upstream's own blockstate does.
- **Red (hosted):** run **50299904626** @ 0550910, groundbox from the auto
  route (`GH_ACTIVE_JOBS=45 >= GH_CONCURRENT_LIMIT=20`): fmt `EXIT:0`; unit
  `EXIT:101` - 22 tests, 20 passed, exactly the two new tests failed
  (`runtime::tests::a_clicked_face_sets_the_wheels_axis_and_handle_side`,
  `runtime::tests::the_handle_side_lies_along_the_wheels_axis`); e2e skipped
  by `needs: ladder`.
- **Between red and green, three ladders measured the API shape:**
  50301300260 - `E0407: method state_for_placement is not a member of trait
  Hooks` (the hook is a `BlockPart`, not a mod hook); 50302314072 - fmt only
  (the `.map(Some)` chain must stay split); 50303005067 - `E0499: cannot
  borrow *r as mutable more than once` (`r.block_key` and `r.block_part` are
  two statements). The final shape ran green.
- **Green (hosted, GitHub Actions):** run **50306643427** @ 6ddf205
  (`https://github.com/AdLf0208/createconnected/actions/runs/50306643427`):
  fmt `EXIT:0`; unit `test result: ok. 22 passed; 0 failed` `EXIT:0`; clippy
  0 warnings `EXIT:0`; package x2 byte-identical (26,576 B, sha256
  `b33190b5…0bee`), check `EXIT:0`, fits `EXIT:0` (`7ec3f5b made for`); e2e
  `PASS` + `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the
  observed `createconnected:crank_wheel[axis=x,facing=east,speed=stop]`
  against the inverted `facing=west`.
- **README sync rebuild:** `verify-sdk-package.py` found the packed README
  differed from the tree (prepare does not copy it), so README.md was
  committed to the test branch (6ddf205) and the pipeline re-ran: run
  50306643427 is the delivered one; the earlier code-green 50304177990 @
  621f1ff carried the superseded package 26,153 B `0adcdf66…`.
- **In game (same default leg):** a crank placed against the stone at
  4,101,58 (clicked east face) reads
  `createconnected:crank_wheel[axis=x,facing=east,speed=stop]`; the same item
  placed on the floor reads
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop]` (a constant
  answer fails one of the two); the turned-crank pin still replies
  `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`.
- **Parent re-check** (`ports/create_reborn` 0.1.20, read-only):
  `grep -rn mechanical_saw ports/create_reborn/src ports/create_reborn/data`
  -> 0 hits (exit 1); `grep -rn brake …` -> 0 hits;
  `grep -rn "stress_impact\|StressImpact\|consumer\|overstress" …` -> 2 hits,
  both comments (`src/runtime.rs:453`, `src/lib.rs:960`). The three rows stay
  blocked with their exact symbols.
- **Delivered:** `createconnected.hmod` 26,576 B sha256
  `b33190b5b979f714befc2f93a51adeae2441a1ea21547aaa45fe490355b50bee`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50306643427`.

Visual: screenshots read-open 2 frame(s), sha256 004a5075046dcb98d08162b84123b705c794c86c10e860cbe0856137d5ddc7f0, f08d8bea145786086c525c2de1392b2160f7d74e7ab488f55be87f479a4847fb, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the turned crank block at
0,100,50 with the chat transcript `ccp_speed createconnected:shear_pin at 1 100
50 rpm=32 class=fwd` and this slice's setblock lines; `shear-pin.png` shows the
loot phase transcript (survival, pickaxe granted, block removed at 0,100,0)
with the pickaxe and the looted pin in the hotbar. Both agree with the parsed
assertions and contradict none.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50306643427 runner_label=ubuntu-24.04, forced by GHSLICE_BACKEND=github; the red ladder run 50299904626 had run groundbox from the auto route, ROUTE_DECISION backend=groundbox kind=full, GH_ACTIVE_JOBS=45 >= GH_CONCURRENT_LIMIT=20); single backend for the delivered run: no other backend ran it

### Changelog

0.1.3: the crank handle side `facing` is carried on both crank wheels (six
values, default north) and derived at placement together with the rotation
`axis` from the clicked face, through a `CrankPlacement` BlockPart's
`state_for_placement`. Blockstates regenerated (54 variants per wheel).
Simplification: upstream's adjacent-cogwheel preferred axis is not carried.

## Slice 6 (0.1.4): the preferred facing axis

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-19):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.2 (`8e5b8928…b7aa`); PR #2926
  (`submit/createconnected-0.1.3`) is OPEN -> next unused version 0.1.4.
  Delivered package at the gate: 26,576 B sha256 `b33190b5…0bee`, manifest
  0.1.3. Log: `ports/_shared/evidence/createconnected-topup/gate-slice6.log`.
- **Upstream rule read** (`hlysine/create_connected` tag `1.3.4-mc1.21.1`,
  commit 741c951e; clean-room read of behaviour): `CrankWheelBlock
  .getStateForPlacement` takes `getPreferredFacing`; with no preference (or
  while the player sneaks) it sets `FACING = clickedFace`, `AXIS =
  clickedFace.axis`; otherwise `FACING = fromAxisAndDirection(preferred.axis,
  nearestLookingDirection.opposite.axisDirection)` and `AXIS = FACING.axis`.
  `getPreferredFacing` scans the six sides in `Direction.values` order: a
  cogwheel (any `ICogWheel`) whose rotation axis differs from the side it sits
  on is remembered; a second, different axis cancels the preference; a
  cogwheel coaxial with its side is ignored. `waterlogged` stays not carried.
- **Rule (runtime.rs, unit-tested):** `is_cogwheel` over the landed cogwheel
  ids plus both crank wheels; `nearest_looking(yaw, pitch)` = Horizon's own
  `Direction.orderedByNearest(entity)[0]` reading at this pin
  (`horizon-world/src/level/place.rs`); `facing_opposite(axis, look)` = the
  direction along `axis` with the opposite `AxisDirection` of the look;
  `preferred_axis([Option<Axis>; 6])` (coaxial sides ignored, different axes
  cancel); `placement_shape_preferred(preferred, look)`.
- **Glue:** the existing `CrankPlacement` `BlockPart`'s `state_for_placement`
  scans the six neighbours in `SIDES` order (`LevelHost::block_state` +
  `state_block` + `state_property("axis")`), skips the scan while
  `context.sneaking`, and writes `facing` then `axis` onto the default state.
- **Red (hosted, groundbox):** run **50466586445** (branch `9c74254`): fmt
  `EXIT:0`; unit `EXIT:101` - 28 tests, 22 passed, exactly the six new tests
  failed (`only_cogwheel_blocks_count_for_the_preference`,
  `the_nearest_looking_direction_snaps_to_the_dominant_axis`,
  `the_preferred_handle_side_is_opposite_the_nearest_look_direction`,
  `a_cogwheel_coaxial_with_its_side_prefers_nothing`,
  `a_neighbouring_cogwheel_prefers_its_axis_over_the_clicked_side`,
  `two_cogwheels_on_different_axes_cancel_the_preference`); e2e skipped by
  `needs: ladder`.
- **Corrected after the red run (test expectation, not the implementation):**
  the conflicting case put the z cogwheel on the north side, where upstream
  ignores it as coaxial (rotation axis == side axis); it now sits on the west
  side so the two axes genuinely conflict.
- **First green attempt (run 50467528524):** ladder green (28 tests, package
  x2, check/fits `EXIT:0`) but e2e `EXIT:1`: the `tp` never set rotation, so
  the player looked south at spawn and `facing_opposite(Y, south)` correctly
  answered `down`. The harness now teleports with yaw 90 (west) before the
  preferred-axis place, as the assertion always assumed.
- **Green (hosted, groundbox):** run **50468168724** (branch `9d07558`,
  README synced): fmt `EXIT:0`; unit `test result: ok. 28 passed; 0 failed`
  `EXIT:0`; clippy 0 warnings `EXIT:0`; package x2 byte-identical
  (`BUILD_CMP=identical`, 29,270 B, sha256 `f524fd58…bbd9`), check
  `EXIT:0`, fits `EXIT:0` (`7ec3f5b made for`); e2e default `PASS` +
  `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1`:
  `expected state at 5,101,60 to contain 'createconnected:crank_wheel[axis=y,facing=down,speed=stop]' (SELFTEST inverted preferred facing), got: '...[axis=y,facing=up,speed=stop]'`.
- **In game (same default leg):** beside `create_reborn:cogwheel[axis=y]`,
  a crank clicked on its east face while looking west reads
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop]`; the same item
  sneaking reads `[axis=x,facing=east]`; against plain stone the same click
  reads `[axis=x,facing=east]`; on the floor `[axis=y,facing=up]`. The whole
  pin/crank suite (mirroring, controls, `/ccp` readouts, loot, drain, craft)
  still passes in the same run.
- **Delivered:** `createconnected.hmod` 29,270 B sha256
  `f524fd5892d674de39e115e15ca23f6fc1b3f7a026ed428286497fa98b57bbd9`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50468168724`.

Visual: screenshots read-open 2 frame(s), sha256 c9ddbfed22114df8a431d750e964de1b5210b05cffdf2ce7d8d99e2ec15f2308, 99cf774978f9c609f9515aaae163a80a2602312335c52ba0b44306598ce2ebdb, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the crank wheel at the turned crank with the chat transcript `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd` and the slice-3 setblock lines; `shear-pin.png` shows the loot phase (survival, iron pickaxe granted, block removed at 0,100,0) with the pickaxe and the looted pin in the hotbar. Both agree with the parsed assertions and contradict none.

CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404; ROUTE_ADMISSION capacity-bypassed with GHSLICE_ADMISSION_BYPASS=1 after GH circuit-open queue-stalled, Sengi credits-exhausted, Groundbox queue 2/2, Circle token invalid); single backend: no other backend ran the delivered run

### Changelog

0.1.4: the crank wheels' placement now takes upstream's preferred facing
axis: a neighbouring cogwheel whose rotation axis differs from the side it
sits on prefers that axis, and the handle side takes the sign opposite the
nearest look direction; two conflicting axes cancel, a coaxial cogwheel is
ignored, and sneaking keeps the clicked face. 28 unit tests (6 new).

## Slice 7 (0.1.5): the crank wheels' waterlogged state

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-21):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.4 (sha256 `f524fd58…bbd9`); no open
  `submit/createconnected-*` PR -> next version `0.1.5`. Delivered package at
  the gate: 29,270 B sha256 `f524fd58…bbd9` (0.1.4). Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice7.log`.
- **The assigned brake row is still pin-gated** (re-derived at parent
  `create_reborn` 0.1.33): `grep -rn brake ports/create_reborn/{src,data}` = 0
  hits; `stress_impact|StressImpact|consumer|overstress` = 2 hits, both
  comments (`src/runtime.rs:478` "Stress *impact* is not modelled (no landed
  consumer takes stress)", `src/lib.rs:1075`); the `Kind` enum has no consumer
  variant (it has `Saw` now - the saw landed since the last re-check). An inert
  brake is refused by the add-on rule, so this slice took the brief's
  alternative family: the crank's `waterlogged`.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`: both crank-wheel blockstates enumerate `axis` x `facing` x
  `waterlogged` (36 variants: 3 axes x 6 facings x 2 values; the shear pin
  carries `axis` only). Upstream `CrankWheelBlock` is a `SimpleWaterloggedBlock`: placement
  reads the position's fluid, `getFluidState` returns water while waterlogged,
  an empty bucket takes it and a water bucket gives it.
- **Rule (runtime.rs, unit-tested):** `state_property(text, key)` (one property
  from a block-state string), `holds_water(value)` (`waterlogged=true`),
  `waterlogged_value(placed_into_water)` and `bucket_action(waterlogged, held)`
  (`Fill` for a water bucket on a dry wheel, `Drain` for an empty bucket on a
  waterlogged one, `None` otherwise).
- **Glue:** `CrankPlacement` (the existing `BlockPart` on both wheels) now also
  writes `waterlogged` at placement - it compares the event fluid with the
  fluid of the engine's own `minecraft:water` state (the reading enderio
  measured as the only reliable one for a content-declared property) - and
  its `remove_block` answers `minecraft:water` for a waterlogged wheel.
  `right_click_block` handles the bucket pair before the crank turn:
  `replace_hand` swaps the hand's stack (the dimstorage pattern at this pin)
  and the click is ended with `InteractionResult::Success`. `Live` carries
  `waterlogged` and `parse_state` uses `state_property`.
- **Content:** `waterlogged` boolean property (default false) on both wheels;
  blockstates regenerated with the property in every variant key (216 per
  wheel), `gen_assets.py --check` clean.
- **Red-first (hosted, GitHub Actions):** run **50745878309** on the branch
  bytes: fmt `EXIT:0`; unit `EXIT:101` - 28 passed, exactly the three new tests
  failed (`a_wheel_placed_into_water_starts_waterlogged`,
  `a_bucket_fills_a_dry_wheel_and_drains_a_waterlogged_one`,
  `block_state_properties_are_read_by_name`); e2e skipped by `needs: ladder`.
  (The run before it, 50736831651, was a fmt-only red; kept honestly.)
- **Green (hosted, GitHub Actions):** run **50773530092** (branch `c04bfc2`,
  `https://github.com/AdLf0208/createconnected/actions/runs/50773530092`):
  fmt `EXIT:0`; unit `test result: ok. 31 passed; 0 failed` `EXIT:0`; clippy
  0 warnings `EXIT:0`; package x2 byte-identical (`BUILD_CMP=identical`,
  32,985 B, sha256 `1412a871…a3ea4`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`7ec3f5b made for`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted waterlogged=false.
  Intermediate reds kept honestly: 50748025557 (fmt), 50748615087 (clippy
  `needless_borrow` on `&event.click`), 50759200346 (e2e: bucket not selected
  by item id after give), 50771195234 (e2e: the slice-6 expectations quoted
  the closing `]`, which the new property moved).
- **In game (same default leg):** placed into a boxed water source at 5,100,45
  reads `[axis=y,facing=up,speed=stop,waterlogged=true]`; the same item on dry
  ground at 2,100,45 reads `waterlogged=false`; the empty-bucket interact reply
  is `inventory_change:{minecraft:bucket:-1,minecraft:water_bucket:1}` and the
  wheel reads `waterlogged=false`; the water-bucket interact on the dry wheel
  replies `{minecraft:bucket:1,minecraft:water_bucket:-1}` and it reads
  `waterlogged=true`; setting it to air answers `minecraft:water[level=1]`. The
  whole pin/crank suite (mirroring, controls, `/ccp` readouts, loot, drain,
  craft, handle side, preferred axis) is green in the same run.
- **Delivered:** `createconnected.hmod` 32,985 B sha256
  `1412a871bab65abe002f41ca924bc40fe7cdd0319f47359dd9e45827a13a3ea4`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50773530092`.

Visual: screenshots read-open 2 frame(s), sha256 124abdbbd5b416a3542fcaa2c13db6f2020a581f78f1f1eba9928487e4cc019c, 36c83b091ff57a0e039a04540e704ef0a72051054f5821ceea88c89a018cb619, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the crank layout setblock lines, the teleport and `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd` with the crank wheels in the hotbar; `shear-pin.png` shows the loot phase (advancement, granted pickaxe, the removal counterfactual at 0,100,0) with the pickaxe and looted pin in the hotbar. Both agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-50773530092/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch run 50773530092 on test/github-actions-createconnected, runner_label=ubuntu-24.04; no dispatch ROUTE_DECISION this slice because prepare's push triggered the run and GitHub was the only healthy backend - Sengi credits-exhausted, Groundbox quota-exhausted, Cloudflare cannot run a cargo slice); single backend: no other backend tried

### Changelog

0.1.5: both crank wheels carry upstream's `waterlogged` state: placed into
water they keep it, an empty bucket drains one into a water bucket and a water
bucket fills a dry one (hand swap + ended click), and a removed waterlogged
wheel leaves water. 31 unit tests (3 new). The brake row stays
`blocked(parent-surface: create_reborn stress consumer/overstress model)`.

## Slice 8 (0.1.6): the parent's machine kinetics bound

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-21):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head (commit `71d0f82`): 0.1.4 (sha256
  `f524fd58…bbd9`), 0.1.2, 0.1.1, 0.1.0; no open `submit/createconnected-*` PR;
  delivered package at the gate 32,985 B sha256 `1412a871…a3ea4` (manifest
  0.1.5) -> next unused version **0.1.6**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice8.log`.
- **Parent surface (read at `ports/create_reborn` 0.1.35, read-only):** the
  machines landed after slice 2's 23-node table. Its own reading
  (`src/lib.rs parse_state`) gives `facing`-derived axes for `mechanical_saw`,
  `mechanical_press`, `basin`, `deployer` and `encased_fan`, the `axis`
  property for `crushing_wheel`, and a constant y axis for `millstone` (its
  block declares `speed` only; `data/create_reborn/horizon/block/millstone.json`).
  The brief names the saw, press, basin, crushing wheel and deployer; the fan
  and millstone are the same landed machine set and are bound too, so no
  landed kinetic node is left unread.
- **Rule (runtime.rs, one new unit test):** `FACING_PARENT` 5 -> 10 (the five
  facing machines), `AXIAL_PARENT` 15 -> 16 (`crushing_wheel`), the new
  `FIXED_AXIS_PARENT` (millstone) with a constant-y branch in `parent_axis`,
  and `is_parent_kinetic` covering it so a machine change re-solves.
- **Red-first (hosted, GitHub Actions):** run **50785434715** on the test
  branch bytes: fmt `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 31
  passed; 1 failed`, exactly
  `runtime::tests::the_parents_machine_kinetics_bind_by_their_own_state_shape`
  (`create_reborn:mechanical_saw facing east is x: left: None right: Some(X)`);
  e2e skipped by `needs: ladder`.
- **Green (hosted, GitHub Actions):** run **50787612859** (branch
  `test/github-actions-createconnected` @ `009c0f2`,
  `https://github.com/AdLf0208/createconnected/actions/runs/50787612859`):
  fmt `EXIT:0`; unit `test result: ok. 32 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (**0 warnings**); package built twice `BUILD_CMP=identical`
  (**33,636 B**, sha256
  `babf58da83e0d60c1a21d05b0da577e0e712316a29a34997921c0e9bc9a24c4f`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`SDK_PIN=7ec3f5b…`); e2e default `PASS` +
  `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1`:
  `expected state at 5,100,45 to contain 'waterlogged=false' (SELFTEST inverted waterlogged placement (selftest, must fail)), got: 'createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]'`.
- **In game (same default leg):** `create_reborn:mechanical_saw[axis_along_first=false,facing=east,flipped=false,speed=fwd]`
  at 0,100,12 -> pin at 1,100,12 reads
  `createconnected:shear_pin[axis=x,speed=fwd]`; `/ccp speed 1 100 12` replies
  exactly `ccp_speed createconnected:shear_pin at 1 100 12 rpm=32 class=fwd`;
  `create_reborn:crushing_wheel[axis=x,speed=rev]` -> pin rev;
  `create_reborn:millstone[speed=fwd]` -> the pin above it `[axis=y,speed=fwd]`;
  the water-wheel 3x3 filler control stays `stop` in the same run. The whole
  pin/crank suite (mirroring, controls, `/ccp` readouts, loot, drain, craft,
  handle side, preferred axis, waterlogged) is green in the same run.
- **Delivered:** `createconnected.hmod` 33,636 B sha256
  `babf58da83e0d60c1a21d05b0da577e0e712316a29a34997921c0e9bc9a24c4f`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50787612859`.

Visual: screenshots read-open 2 frame(s), sha256 3c2faee8365375d6b10599849f855c42206858dfcdd68b683dc409d8d8727121, 1c17820978d7617523bde97c4d89666fcefcfb7e17f2ed9f24561f9e6ca641cb, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the crank-layout setblock lines, the teleports and `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd` with the crank wheels in the hotbar; `shear-pin.png` shows the loot phase (survival, the granted iron pickaxe, the advancement, the removal counterfactual at 0,100,0) with the pickaxe and looted pin in the hotbar. Both agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-50787612859/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs 50785434715 red and 50787612859 green on test/github-actions-createconnected, runner_label=ubuntu-24.04; no dispatch ROUTE_DECISION this slice because prepare's push triggered the run - the earlier dispatch attempt was refused `ROUTE_ADMISSION backend=github allowed=no reason=queue-backlog`; Sengi credits-exhausted, Groundbox quota-exhausted, Cloudflare cannot run a cargo slice); single backend: no other backend tried

### Changelog

0.1.6: the shear pin binds the parent's machine kinetics: `mechanical_saw`,
`mechanical_press`, `basin`, `deployer` and `encased_fan` by their `facing`
axis, `crushing_wheel` by its `axis`, and `millstone` around its fixed y
axis. 32 unit tests (1 new). The brake row stays
`blocked(parent-surface: create_reborn stress consumer/overstress model)` and
the shear-pin cutting recipe stays
`blocked(parent-surface: create_reborn:mechanical_saw)` (the saw reads its
compiled `sawing_for` table, not merged data recipes).

## Slice 9 (0.1.7): the gearbox derivatives as kinetic junctions

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-21):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.4 (sha256 `f524fd58…bbd9`), 0.1.2,
  0.1.1, 0.1.0; no open `submit/createconnected-*` PR; delivered package at the
  gate 33,636 B sha256 `babf58da…4c4f` (manifest 0.1.6, queued for publication)
  -> next unused version **0.1.7**. `precheck-mod.py` exits 3 for a continuation
  (already `ported-partial`, registry entry ours) as expected; the licence gate
  is the dispatch authority. Parent port on disk: `create_reborn` 0.1.35.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`. The four families are kinetic transmission blocks:
  `cross_connector` (a plain `Block`, `axis` state only, upstream
  `IConnectionForwardingBlock`), `parallel_gearbox` and `six_way_gearbox`
  (`RotatedPillarKineticBlock` + `SplitShaftBlockEntity`), and
  `kinetic_bridge` + `kinetic_bridge_destination` (a `DirectionalKineticBlock`
  pair, the destination a `GeneratingKineticBlockEntity`). Their recipes:
  cross_connector shaped ` s `/`sgs`/` s ` (`create:gearbox` + 4
  `create:shaft`), parallel_gearbox shapeless (`create:gearbox` +
  `create:large_cogwheel`), six_way_gearbox shaped `lc `/`csc`/` cl`
  (`create:cogwheel` x4 + `create:large_cogwheel` x2 + `create:andesite_casing`),
  kinetic_bridge shaped ` b `/`scs`/` b ` (`create:brass_casing` x2 +
  `create:clutch` + `create:shaft` x2).
- **Wiring:** every recipe ingredient binds to our parent id `create_reborn`
  (gearbox, shaft, cogwheel, large_cogwheel, andesite_casing, brass_casing,
  clutch) - never upstream `create:` ids.
- **Rule (runtime.rs, unit-tested):** `walk` (a pin's connection crosses our
  junctions: the cross passes it perpendicular to its axis, the parallel
  gearbox relays only across its shaft faces, the six-way on any face - each
  inverted by the upstream `SplitShaft` sign - and the bridge pair only along
  its facing axis); `gearbox_sign` (upstream `getRotationSpeedModifier` as a
  sign: direction equality, plus the six-way's axis-membership flip);
  `shaft_towards` (each kinetic block's `hasShaftTowards`, ours and the
  parent's); `junction_axis`; `cross_placement_axis` (upstream
  `CrossConnectorBlock.getStateForPlacement`, including its vertical quirk);
  `block_name`, `face_step`, `step_face`, `step_axis`, `negate`, `offset`.
- **Glue:** `met_from_state` classifies one block for the walk; `resolve_side`
  walks from a pin's end through the junctions (bounded by
  `MAX_FORWARD_DEPTH = 8`) before `solve_pin` sees a neighbour, so every pin
  readout, `/ccp speed` reply and drain goes through it; `CrossPlacement`
  derives the cross's axis at placement (preferred shaft axis, then the look;
  sneaking keeps the clicked face only with a preference); `BridgePlacement`
  derives the bridge's facing and refuses a taken destination position;
  `BridgeLink` takes the source with a destination the player breaks; the
  `level_tick_post` pass keeps each bridge source's destination true (create,
  correct, or remove the source) and removes a destination whose source is
  gone.
- **Content:** five blocks (cross_connector, parallel_gearbox, six_way_gearbox,
  kinetic_bridge with items; kinetic_bridge_destination without one, as
  upstream), four recipes, five loot tables (the destination drops one kinetic
  bridge), pickaxe tag, creative tab; textures, models, blockstates and lang
  regenerated by `tools/gen_assets.py` (`--check` clean), zero jar bytes.
- **Simplifications recorded:** the pin solver is linear, so a junction relays
  only between opposite faces (a pin on a side face of a gearbox is not driven
  by a source on another side); the six-way's 0.5x/2x magnitude is not modelled
  (the pin carries a speed class, not an rpm); the junction blocks carry no
  speed state of their own (no kinetic network solver); encasing (right-click
  with a casing) and the vertical gearbox item variants are not carried; when a
  bridge source's front is blocked upstream destroys it with drops, here the
  removal is drop-free and the item comes from the loot of the half the player
  breaks.

### Red first (hosted)

- run **50813368486** @ `0b64dc8`: fmt `EXIT:0`; unit `EXIT:101` -
  `test result: FAILED. 32 passed; 9 failed; 0 ignored`, exactly the nine new
  tests (`a_cross_connector_passes_perpendicular_and_stops_on_its_axis`,
  `a_parallel_gearbox_inverts_along_its_shaft_faces`,
  `a_six_way_gearbox_inverts_on_every_face`,
  `the_kinetic_bridge_forwards_along_its_facing_axis`,
  `a_forwarded_chain_stops_at_the_depth_limit`,
  `the_split_shaft_modifier_follows_the_upstream_signs`,
  `a_cross_connector_is_placed_by_the_looking_axis`,
  `a_kinetic_shaft_face_follows_each_blocks_own_rule`,
  `every_junction_reports_its_rotation_axis`) against the placeholder rules;
  e2e skipped by the `needs: ladder` gate. Earlier reds kept honestly:
  50802836270 (fmt only, rustfmt diffs applied verbatim), 50804136401 (compile:
  `#[mod_api::horizon_part]` missing on the new part impls, and `LevelRef` has
  no registry reads - they are `LevelHost`/`Host` methods), 50809378985 (fmt:
  import reflow + one blank line).
- **Green:** run **50846346270** @ `a6ca189`
  (`https://github.com/AdLf0208/createconnected/actions/runs/50846346270`):
  fmt `EXIT:0`; unit `test result: ok. 41 passed; 0 failed` `EXIT:0`; clippy
  0 warnings `EXIT:0`; package built twice `BUILD_CMP=identical` (**52,416 B**,
  sha256 `105cc2979e1b4cbb55583e1abe1667b39519fad77f0446aac849fdc1def75b0c`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`SDK_PIN=7ec3f5b…`); e2e default `PASS` +
  `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false`.
- **In game (same default leg):** the cross connector forwards a perpendicular
  connection (`create_reborn:shaft[axis=x,speed=fwd]` -> `cross_connector[axis=y]`
  -> pin `[axis=x,speed=fwd]`, `/ccp speed 2 100 70` exactly
  `ccp_speed createconnected:shear_pin at 2 100 70 rpm=32 class=fwd`) and
  isolates its axis face (a pin above stays stop although a shaft sits below);
  the parallel gearbox relays inverted (pin rev) and has no shaft on its axis;
  the six-way gearbox relays inverted on a side face AND on its axis face (rev
  source below -> pin fwd); the kinetic bridge source creates its destination
  `[facing=east]`, the pair forwards the back shaft fwd through it, a side pin
  stays stop; removing the source removes the destination (pin drains) and
  breaking the destination removes the source. All four recipes craft in a real
  crafting table from the parent items, every ingredient consumed, and the
  cross connector crafted last places as an item reading
  `cross_connector[axis=x]` (player looking west).
- **Delivered:** `createconnected.hmod` 52,416 B sha256
  `105cc2979e1b4cbb55583e1abe1667b39519fad77f0446aac849fdc1def75b0c`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50846346270`.

Visual: screenshots read-open 2 frame(s), sha256 4a4f956bf5849509f29e6634bf628071b5704f9d8f243b870e52c3977ee4f705, 5acb63eaf1dc5fccacbf641b93ae52a74d39d5395081cf4b3b13178124b52d2e, verdict recorded, PNGs deleted

The `crank.png` frame (End, dragon bar) shows the crank layout's setblock lines,
the teleports and `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32
class=fwd` with the crank wheel and pin in view and crank items in the hotbar;
`shear-pin.png` shows the survival loot phase (advancement [Isn't It Iron
Pick?], granted pickaxe held, removal counterfactual at 0,100,0) with the
pickaxe selected and the looted pin in the hotbar. Both agree with the parsed
assertions and contradict none. Verdict text:
`ports/_shared/evidence/createconnected/shots-50846346270/shots-verdict.txt`;
manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs 50813368486 red and 50846346270 green on test/github-actions-createconnected, runner_label=ubuntu-24.04; no dispatch ROUTE_DECISION this slice because prepare's push triggered the run - the queue was saturated, GH_ACTIVE_JOBS 11-16 of 20 with 61 queued runs and the earlier run stalled past the queue-age watchdog; Sengi credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid, Cloudflare cannot run a cargo slice); single backend: no other backend tried

### Changelog

0.1.7: the gearbox derivatives are carried as kinetic junctions: cross
connector (forwards a pin's connection perpendicular to its axis, isolates the
axis, upstream placement rule), parallel gearbox (relays inverted across its
shaft faces), six-way gearbox (relays inverted on every face), and the kinetic
bridge pair (the source owns the destination it points at, the pair forwards
along the facing axis, both halves go together). Five blocks, four recipes
from the parent's own items, five loot tables. 41 unit tests (9 new). The
brake/overstress and shear-pin cutting rows stay blocked.

## Slice 10 (0.1.8): the lateral relay of the gearbox family

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head at the gate: 0.1.6; PR #3522
  (`submit/createconnected-0.1.7`, 52,416 B `105cc297…b0c`) was OPEN then and
  merged during the slice, so `main` now carries 0.1.7 with no open
  `submit/createconnected-*` PR -> next unused version **0.1.8**. Delivered
  package at the gate: 52,416 B sha256 `105cc297…b0c` (manifest 0.1.7). Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice10.log`.
- **Upstream rule read** (`hlysine/create_connected` tag `1.3.4-mc1.21.1`,
  commit 741c951e; clean-room behavioural read):
  `ParallelGearboxBlockEntity.getRotationSpeedModifier(face, source)` compares
  only `face.getAxisDirection() == source.getAxisDirection()` (+1, else -1);
  `SixWayGearboxBlockEntity` adds the axis-membership flip and the -0.5/-2
  magnitude when exactly one of the two faces lies on the block axis;
  `SixWayGearboxBlock` has a shaft on every face, `ParallelGearboxBlock` on
  every face perpendicular to its axis; `CrossConnectorBlock.forwardConnection`
  keeps the direction (never turns a corner), and the kinetic bridge pair
  forwards along its facing axis.
- **Rule (runtime.rs, unit-tested):** `walk` is now a bounded breadth-first
  search over `(position, heading, inversion)` states (`Path` with `ahead`/
  `turned`, `enqueue` deduped by `WalkState`): a gearbox relays the connection
  out of every shaft face except the entry, each exit applying its own
  upstream sign; the cross connector and the bridge pair stay straight; a
  kinetic block ends a path only when it has a shaft towards the approach
  (`step_axis(negate(heading)) == its axis`). `solve_pin` now takes the two
  landed speed classes (`[Option<SpeedClass>; 2]`) and answers the first
  connected end (the walk is the coaxiality judge; `Neighbour` is gone).
- **Red (hosted):** run **50946231003** @ b742817: fmt `EXIT:0`; unit
  `EXIT:101` - `test result: FAILED. 42 passed; 2 failed`, exactly
  `a_six_way_relays_laterally_between_side_faces` and
  `a_parallel_gearbox_relays_laterally_by_the_axis_direction_rule`; e2e
  skipped by `needs: ladder`. Earlier compile red kept honestly: 50940706872
  (E0716 x10: the test helper borrowed a temporary table; `path` now takes the
  array by value).
- **Intermediate reds after the red run (kept honestly):** 50947880793 @
  57f1970 - unit 43 passed, 1 failed
  (`a_parallel_gearbox_relays_laterally_by_the_axis_direction_rule`): the
  junction's sign was applied once from the straight exit instead of per exit
  face; 50960609708 @ b9f0652 - unit 43 passed, 1 failed
  (`a_six_way_gearbox_inverts_on_every_face`): a stale expected `Landed` axis
  (Y) after its kinetic became coaxial (X).
- **Green (hosted, GitHub Actions):** run **50961730175** @ 24295cb
  (`https://github.com/AdLf0208/createconnected/actions/runs/50961730175`):
  fmt `EXIT:0`; unit `test result: ok. 44 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**53,843 B**, sha256 `d55039bf…5087`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false`.
- **In game (same default leg, slice-10 phase):** shaft[axis=x,fwd] west of a
  six-way, pin south of it reads `[axis=z,speed=rev]` (south in, west out);
  the straight rig's pin east reads `[axis=x,speed=rev]`; `/ccp speed 1 100 93`
  replies exactly `ccp_speed createconnected:shear_pin at 1 100 93 rpm=-32
  class=rev`; flipping both sources to rev flips both pins to `fwd`. The whole
  pin/crank/junction suite is green in the same run.
- **Delivered:** `createconnected.hmod` 53,843 B sha256
  `d55039bfb455e4abcf9c82021205419c717f18d662533aa25d8873f1f3e95087`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50961730175`.

Visual: screenshots read-open 3 frame(s), sha256 3851945bf7dee65878b7c15b0399ed4fb3bc402ba818f1ac668039d44f3373cf, 33eafeb428a8b28868b57e971808001c00fd310827d3dc48fb63792a325514c4, 6c0cc355f22d31249362d9c0cb39e32eb69e00bd291b79b19dfee86c36d21c92, verdict recorded, PNGs deleted

The `lateral.png` frame shows the slice-10 rig (the six-way with its shaft, the pin in view) and the transcript with the setblocks, the teleport to 3.5,101,92.5 and `ccp_speed createconnected:shear_pin at 1 100 93 rpm=-32 class=rev`; `crank.png` shows the turned crank with `ccp_speed ... at 1 100 50 rpm=32 class=fwd` and the crank wheel in the hotbar; `shear-pin.png` shows the survival loot phase (advancement, granted pickaxe, removal counterfactual at 0,100,0, looted pin in the hotbar). All agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-50961730175/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: red 50946231003, failed 50947880793, failed 50960609708, green 50961730175; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs - the queue was congested with GH circuit-open queued-stalled while Sengi was credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid, Cloudflare cannot run a cargo slice); single backend: no other backend tried

### Changelog

0.1.8: the gearbox relay is lateral - `walk` is a bounded breadth-first
search, so a connection leaving a parallel or six-way gearbox may exit any
shaft face except the one it entered, each exit carrying its own upstream
sign; a kinetic block ends a path only when it has a shaft towards the
approach, and `solve_pin` takes the resolved speed classes. 44 unit tests
(3 new). The six-way's 0.5x/2x magnitude stays not modelled (the pin carries a
speed class, not an rpm).

## Slice 11 (0.1.9): the encased cross connector variants

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.7 (PR #3522 merged
  2026-12-22T02:24:29Z); no open `submit/createconnected-*` PR on GitHub and no
  open createconnected MR on GitLab (project 89912220 scanned). Delivered
  package at the gate: 53,843 B sha256 `d55039bf…5087`, manifest 0.1.8
  (verified in the working tree and queued for publication as a snapshot) ->
  next unused version **0.1.9**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice11.log`.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`: `com/hlysine/create_connected/content/crossconnector/EncasedCrossConnectorBlock.class`;
  blockstates + item models + loot tables for `andesite_encased_cross_connector`
  and `brass_encased_cross_connector` (axis variants only, same axis property);
  lang "Andesite/Brass Encased Cross Connector"; no recipe (the variant comes
  from the interaction).
- **Upstream analysis (clean-room behaviour read, `hlysine/create_connected`
  tag `1.3.4-mc1.21.1`, commit 741c951e; clone deleted after the findings):**
  `CrossConnectorBlock implements EncasableBlock`; its `useItemOn` passes the
  click when the player sneaks or cannot build, else calls `tryEncase`.
  `EncasedCrossConnectorBlock extends CrossConnectorBlock implements
  EncasedBlock`: `handleEncasing` keeps `AXIS`; `onSneakWrenched` switches back
  to the plain cross with the same axis; its loot table drops
  `create_connected:cross_connector` (never itself or the casing); its shape is
  a full cube and its clone item is the casing unless the hit face lies on the
  rotation axis.
- **Wiring:** the casing items are our parent's `create_reborn:andesite_casing` /
  `create_reborn:brass_casing` (both `item: true` blocks) and the removal tool
  is `create_reborn:wrench` (shipped by the parent since its slice 30) — never
  upstream `create:` ids.
- **Rule (runtime.rs, unit-tested):** `ANDESITE_ENCASED_CROSS` /
  `BRASS_ENCASED_CROSS` / `ENCASED_CROSSES`, `ANDESITE_CASING` / `BRASS_CASING` /
  `WRENCH`, `is_encased_cross`, `is_cross_like` (plain or encased),
  `encased_variant` (casing item -> variant), `CasingAction` and
  `casing_action(block, held, secondary_use)` (encase a plain cross unless
  sneaking; unencase a sneak wrench click; never re-encase). `JUNCTIONS` 5 -> 7
  (both encased ids), so `is_junction`, `shaft_towards` and `junction_axis`
  treat them exactly like the plain cross (shaft perpendicular to the axis,
  never on it).
- **Glue:** `met_from_state` classifies every cross-like id as `Met::Cross`, so
  the pin's `walk` forwards through an encased cross identically.
  `right_click_block` reads the clicked block and its axis, then
  `replace_cross` writes the target state (axis constraint) with
  `BlockUpdateFlags::NEIGHBORS | CLIENTS`; on encase it consumes one casing via
  `shrink_hand` (the hand slot, cleared at zero; no consumption in creative,
  upstream's `stack.shrink(1)` under `!player.isCreative()`). The sneak state is
  `PlayerRef::is_secondary_use_active`. Both paths cancel the click with
  `InteractionResult::Success`.
- **Content:** two blocks (`andesite_encased_cross_connector`,
  `brass_encased_cross_connector`, iron-block template, `axis` only, item),
  two loot tables dropping the plain cross, the pickaxe tag and the creative
  tab; textures, block models, axis blockstates, item models and lang
  regenerated by `tools/gen_assets.py` (`--check` clean, 42 generated files),
  zero jar bytes.
- **Simplifications recorded:** the un-encasing returns no casing and drops no
  item (upstream's `onSneakWrenched` switches the block and its loot drops only
  the plain cross); a non-sneak wrench click on the encased block is not a
  rotation (upstream `IWrenchable` would rotate the axis); the encased block's
  full-cube shape and the clone-item rule are not modelled; the vertical
  parallel/six-way item variants stay not carried (item shapes only).
- **Red-first (hosted, GitHub Actions):** the tests first, placeholders
  returning nothing: fmt-only red **50974567912** (one rustfmt diff in lib.rs,
  applied verbatim), then run **50975712072** (@ 4b64c47): fmt `EXIT:0`;
  unit `EXIT:101` - `test result: FAILED. 44 passed; 4 failed`, exactly
  `runtime::tests::a_casing_encases_the_cross_connector`,
  `runtime::tests::the_cross_family_is_cross_like_and_forwards_like_the_plain_one`,
  `runtime::tests::the_casing_action_follows_the_upstream_click_rules` and
  `tests::an_encased_cross_state_is_met_as_a_cross`; e2e skipped by
  `needs: ladder`.
- **Intermediate red kept honestly:** run **50978371530** (@ 8d5fe6d) failed to
  compile with five errors: the player reads are extension methods on
  `PlayerRef` (`is_secondary_use_active`, `has_infinite_materials`), not host
  methods; `block_state_string` returns an owned `String`; and `LevelRef::set_block`
  returns `Result<bool, LevelWriteError>` (now `unwrap_or(false)`).
- **Green (hosted, GitHub Actions):** run **50979667401** (@ dd7ef86,
  `https://github.com/AdLf0208/createconnected/actions/runs/50979667401`):
  fmt `EXIT:0`; unit `test result: ok. 48 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**60,908 B**, sha256 `bfeaf14b…47fc`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the before/after differential and the axis-face control).
- **In game (same default leg, slice-11 phase):** the plain cross first reads
  `[axis=y]` with its pin `[axis=x,speed=fwd]` and the axis-face pin `stop`;
  the casing interact reply is
  `{"block":{"block":"createconnected:andesite_encased_cross_connector",...,"state":"createconnected:andesite_encased_cross_connector[axis=y]"},"block_before":"createconnected:cross_connector[axis=y]","changed":true,"inventory_change":{"create_reborn:andesite_casing":-1},...}`;
  the casing count reads 1 (2 -> 1); the pin still reads `[axis=x,speed=fwd]`
  and the axis-face pin `stop`; the encased break reply is
  `{"block":"minecraft:air","block_before":"createconnected:andesite_encased_cross_connector[axis=y]","drops":{"createconnected:cross_connector":1}}`
  and the pin drains to `stop`; the brass interact reply reads
  `createconnected:brass_encased_cross_connector[axis=y]` with
  `{"create_reborn:brass_casing":-1}`, its pin `fwd`; the sneak wrench reply is
  `{"block":"createconnected:cross_connector","block_before":"createconnected:brass_encased_cross_connector[axis=y]","changed":true,...}`
  and the stripped cross still forwards `fwd`.
- **Delivered:** `createconnected.hmod` 60,908 B sha256
  `bfeaf14bc2549543c5e9f4f66dbba80b93b03bc5a8e541ea515b913a6f5f47fc`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50979667401`.

Visual: screenshots read-open 4 frame(s), sha256 fd5ec45c121644e8da8220093439e0f69f83a9bfcd6047f234890981698f0833, a7ca2785d2fd83a0f7d6ac14c1759c7ba0fb09f30ad465365401cebe3141beaa, 0cb7bfa68a2e97ce69339a4ba61906870790f62f642d89b48ab3a7bc52c5f2e4, c16ddc6a68c36132fd8674b748c0e09d18db49f0e862cca386d56243181c0df9, verdict recorded, PNGs deleted

The `encased.png` frame shows the andesite-encased cross connector at 1,100,72 (brass cross groove on the grey andesite plate) with the rig's setblock lines, the survival switch, "Removed 2 item(s)", "Gave 2 [Andesite Casing]" and the teleport; `crank.png` shows the turned crank with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`; `lateral.png` shows the six-way rig with `ccp_speed ... at 1 100 93 rpm=-32 class=rev`; `shear-pin.png` shows the survival loot phase (granted pickaxe, removal counterfactual at 0,100,0). All agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-50979667401/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: fmt red 50974567912, test red 50975712072, compile red 50978371530, green 50979667401; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs); single backend: no other backend tried

### Changelog

0.1.9: the cross connector is encasable like upstream: clicking it with the parent's andesite or brass casing replaces it in place with the matching encased variant (axis kept, one casing consumed outside creative), the encased variants forward a pin connection exactly like the plain cross (perpendicular to the axis, axis isolated), their loot drops the plain cross, and a sneak wrench click strips the casing back. 48 unit tests (4 new).

## Slice 12 (0.1.10): the wrench turn on the cross family

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.8 (PR #3575 merged
  2026-12-22T05:59:13Z), no open `submit/createconnected-*` PR; delivered
  package 60,908 B sha256 `bfeaf14b…47fc` (manifest 0.1.9, queued for
  publication - the queued 0.1.8/0.1.9 snapshots were never touched) -> next
  unused version **0.1.10**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice12.log`.
- **The assigned kinetic rows re-checked at parent `create_reborn` 0.1.37
  (read-only):** `grep -rn brake ports/create_reborn/{src,data}` = 0 hits;
  `stress_impact|StressImpact|consumer|overstress` = 2 hits, both comments
  (`src/runtime.rs:484`, `src/lib.rs:1102`), and the `Kind` enum has no
  consumer variant. The `mechanical_saw` is landed now, but its sawing table
  is compiled from the parent's jar (`src/runtime/sawing.rs`,
  `sawing_for` a static lookup) and the parent registers no recipe type
  (`register_recipe_type` 0 hits), so an addon cannot add a cutting recipe and
  the pin can never be an output. Both rows stay blocked with their exact
  symbols; this slice took the brief's workable alternative.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`: `com/hlysine/create_connected/content/crossconnector/`
  holds `CrossConnectorBlock` (+`$1`) and `EncasedCrossConnectorBlock`; the
  wrench path itself lives in Create's library (`IWrenchable`), not the jar.
- **Upstream analysis** (clean-room behaviour read; `hlysine/create_connected`
  tag `1.3.4-mc1.21.1`, commit 741c951e: `CrossConnectorBlock.java`,
  `EncasedCrossConnectorBlock.java`; Create `mc1.21.1/dev`: `IWrenchable.java`,
  `WrenchItem.java`, `RotatedPillarKineticBlock.java`):
  `CrossConnectorBlock extends Block implements IWrenchable, …`;
  `WrenchItem.useOn` calls `onWrenched` unless the player sneaks (then
  `onSneakWrenched`); `IWrenchable.getRotatedBlockState` turns
  `RotatedPillarKineticBlock.AXIS` (the same `BlockStateProperties.AXIS` our
  cross declares) by `axisAsFace(axis).getClockWise(clickedFace.getAxis())` - a
  click on the block's own axis keeps it, any other click swaps in the third
  axis - and `onWrenched` answers SUCCESS even when nothing changed. The
  encased variant inherits the turn (it overrides only `onSneakWrenched`,
  `getShape` (a full cube), the clone item, `getRequiredItems` and
  `handleEncasing`).
- **Rule (runtime.rs, unit-tested):** `WrenchAction { Rotate(Axis), None }`,
  `wrench_axis(axis, clicked)` (same axis keeps it, otherwise the third axis),
  `wrench_action(block, held, secondary_use, axis, clicked)` (wrench + not
  sneaking + cross-like -> Rotate; anything else None, so sneaking stays the
  casing path).
- **Glue:** `right_click_block` reads the clicked block and its axis, and after
  the casing match turns it with `set_block_property(pos, "axis", turned)`
  (UPDATE_ALL: neighbours and clients told) and cancels the click with
  `InteractionResult::Success`. The clicked axis comes from
  `event.click.hit.face`.
- **Red-first (hosted, GitHub Actions):** fmt-only red **50987886109** (one
  rustfmt diff applied verbatim), then run **50989196597** @ `f55f62f`:
  fmt `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 48 passed; 2 failed`,
  exactly `runtime::tests::a_wrench_turns_the_cross_axis_around_the_clicked_face`
  and `runtime::tests::the_wrench_action_turns_crosses_only_without_sneaking`;
  e2e skipped by `needs: ladder`.
- **Green (hosted, GitHub Actions):** run **50994321288** @ `548c66b`
  (`https://github.com/AdLf0208/createconnected/actions/runs/50994321288`):
  fmt `EXIT:0`; unit `test result: ok. 50 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**62,186 B**, sha256 `2c81aee7…6481`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the before/after differential and the stick control).
- **Intermediate red kept honestly:** run **50991241613** had a green ladder
  (package 62,186 B `2c81aee7…`) but e2e `EXIT:1` after the new phase passed,
  at the pre-existing `/ccp speed 1 100 0` readout (`no shear pin at 1 100 0`).
  The pin was asserted present earlier in the same run and no command line
  touched it afterwards; it sits on the End's central island where the dragon
  destroys blocks not in `#dragon_immune` (pin source
  `game/mobs/dragon/walls.rs`), but the state at failure was not captured, so
  the cause stays unproven. The harness now echoes the block and re-establishes
  the readout rig before `/ccp` (the mirroring itself is asserted earlier); the
  green run echoed `pin A before the readout:
  "createconnected:shear_pin[axis=x,speed=fwd]"`.
- **In game (same default leg, slice-12 phase):** `cross_connector[axis=y]`
  over a y shaft and under a pin: the pin reads `stop` (the axis face is
  isolated); a wrench click on the east face replies
  `{"block_before":"createconnected:cross_connector[axis=y]", "state":"createconnected:cross_connector[axis=z]", "changed":true}` and the same pin now reads `fwd`; a second click turns it back `[axis=y]` and the pin drains to `stop`; a stick click replies `changed:false` and the axis stays `y`; the encased variant turns `andesite_encased_cross_connector[axis=y] -> [axis=z]` with its id kept, and a sneak wrench strips it to `cross_connector[axis=z]`.
- **Shape note:** upstream's encased cross is a full cube (`Shapes.block()`); both our cross forms ride the `minecraft:iron_block` template, so the collision is a full cube (the plain cross's shaped outline is a recorded deviation, not readable by `ctl`).
- **Delivered:** `createconnected.hmod` 62,186 B sha256
  `2c81aee72168147966cac8e9a7e309ed411d1e5d4d639019c43c76acb1756481`,
  deployed by `gh-slice.sh mirror` from `hmod-package-50994321288`.

Visual: screenshots read-open 4 frame(s), sha256 0c5f2c77b99c6591b09730292a01278fa66e77e202b130290544468958d48e65, b389d6112e6ad96c006cfcd7a52ec0f411815db48758715b0f95367c346dbddf, 1c7fa1f05a94ad0c82e4bb5054901d6ff9dbaef04d53d6e1f3944a8ee59d99d9, 9cc4f7f74a756889f5e232d19c58a7635e13d1a73097464fa0d51ccada470a54, verdict recorded, PNGs deleted

The `encased.png` frame shows the encased cross rig at 1,100,72 with the rig setblock transcript, the survival switch, "Removed 2 item(s)", "Gave 2 [Andesite Casing]" and the teleport to 2.5,101,72.5; `crank.png` shows the turned crank with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`; `lateral.png` shows the six-way rig with `ccp_speed ... at 1 100 93 rpm=-32 class=rev`; `shear-pin.png` shows the loot/removal phase (granted pickaxe, removal counterfactual at 0,100,0). All agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-50994321288/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: fmt red 50987886109, test red 50989196597, e2e-failed 50991241613, green 50994321288; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs); single backend: no other backend tried

### Changelog

0.1.10: a non-sneak click with the parent's wrench turns a cross connector's axis 90 degrees around the clicked face (a click on the block's own axis keeps it, any other face swaps in the third axis; upstream IWrenchable.getRotatedBlockState), on the plain and the encased variants alike; a sneak wrench still strips the casing. 50 unit tests (2 new). The brake/overstress and shear-pin cutting rows stay blocked (re-derived at parent 0.1.37).

## Slice 13 (0.1.11): the plain cross's sneak-wrench dismantle

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.8; no open `submit/createconnected-*`
  PR; delivered package 62,186 B sha256 `2c81aee7…6481` (manifest 0.1.10,
  queued for publication - the queued 0.1.9/0.1.10 snapshots were never
  touched) -> next unused version **0.1.11**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice13.log`.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`: `com/hlysine/create_connected/content/crossconnector/`
  holds `CrossConnectorBlock` (+`$1`) and `EncasedCrossConnectorBlock`; the
  wrench itself and its `IWrenchable` default live in Create's library, not
  the jar.
- **Upstream rule** (clean-room behaviour read recorded in slice 12:
  `IWrenchable.java`, `WrenchItem.java`; the jar census above):
  `WrenchItem.useOn` calls `onSneakWrenched` while the player sneaks;
  `IWrenchable.onSneakWrenched` rolls `Block.getDrops`, hands them to a
  non-creative player with `Inventory.placeItemBackInInventory`, then
  `Level.destroyBlock(pos, false)`. `EncasedCrossConnectorBlock` overrides it
  to switch back to the plain cross (carried in slice 11), so this slice is
  the plain cross's half.
- **Rule (runtime.rs, unit-tested):** `DismantleAction { DestroyWithDrops,
  DestroyWithoutDrops, None }`, `dismantle_action(block, held, secondary_use,
  creative)`: a sneak wrench click on `cross_connector` is a destroy, with
  drops for a survival player and none for a creative one; the encased
  variant, a non-sneak click, another item and another block are `None`.
- **Glue:** `right_click_block` runs the rule after the casing and turn paths.
  `DestroyWithDrops` calls `dismantle_with_drops`: `block_drops` rolls the
  loot as the wrench-holding player (`EntityRef::from(player)`), `destroy_block
  (pos, false, …)` removes the block with no second drop, then `give_stack`
  hands each stack over (the pin's `Inventory.placeItemBackInInventory`). The
  destroy runs before the hand-over so a refused write never duplicates the
  item. `DestroyWithoutDrops` is `destroy_block(pos, false, …)` alone. The
  creative read is `PlayerRef::is_creative` (upstream `isCreative`); the click
  is cancelled with `InteractionResult::Success`.
  A plain `PlayerRef::destroy_block` was rejected on the artefact: the wrench
  is not a harvest tool for the iron-block-template cross
  (`requires_tool: true`), so the player-break path's loot step would drop
  nothing.
- **tools/e2e.sh**: slice-13 phase on the slice-12 rig - the non-sneak wrench
  click turns `[axis=y]` to `[axis=z]` and keeps the block; in survival the
  sneak click removes it and the inventory cross count rises 0 -> 1; in
  creative the sneak click removes it with no drop (0 -> 0).
- **Red-first (hosted, GitHub Actions):** run **51002409775** @ 3ad4737 on the
  branch bytes with the rule as a placeholder: fmt `EXIT:0`; unit
  `EXIT:101` - `test result: FAILED. 50 passed; 2 failed`, exactly
  `runtime::tests::a_sneak_wrench_dismantles_only_the_plain_cross` and
  `runtime::tests::a_survival_player_gets_the_dismantled_drops_and_a_creative_one_does_not`;
  e2e skipped by `needs: ladder`.
- **Intermediate reds kept honestly:** **51004655599** fmt only (the
  `dismantle_action` scrutinee line was pre-broken; rustfmt joins it - applied
  verbatim); **51005398024** ladder green (package 64,391 B `1739bf1a…`) but
  e2e `EXIT:1`: the first glue handed the drops over and never removed the
  block (sneak reply `"changed":false,
  "inventory_change":{"createconnected:cross_connector":1}` while the block
  stayed `[axis=z]`). Fixed by destroying the block in the same arm, before
  the hand-over.
- **Green (hosted, GitHub Actions):** run **51006974372** @ 7c11843
  (`https://github.com/AdLf0208/createconnected/actions/runs/51006974372`):
  fmt `EXIT:0`; unit `test result: ok. 52 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**64,438 B**, sha256 `bc9f92fa…cfc2`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the before/after inventory differential, the non-sneak
  turn differential and the creative no-drop differential).
- **In game (same default leg, slice-13 phase):** the non-sneak wrench reply
  is `{"block_before":"createconnected:cross_connector[axis=y]",
  "state":"createconnected:cross_connector[axis=z]","changed":true}` (block
  kept); the survival sneak reply is `{"block":{"block":"minecraft:air",…},
  "block_before":"createconnected:cross_connector[axis=z]","changed":true,
  "inventory_change":{"createconnected:cross_connector":1}}` and the count
  reads 0 -> 1; the creative sneak reply removes `cross_connector[axis=y]`
  with `"inventory_change":{}` and the count stays 0 -> 0.
- **Delivered:** `createconnected.hmod` 64,438 B sha256
  `bc9f92fa2dc06c1d2ec68611bdf327108650023e97fdffb252c2adb38a47cfc2`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51006974372`.
- **Simplifications recorded:** the sneak-wrench destroy is carried for the
  plain cross only - the other junction blocks (parallel/six-way gearbox,
  kinetic bridge pair) inherit upstream `IWrenchable` defaults too but are left
  for a later slice; no wrench sounds; the encased variant still strips to the
  plain cross with no casing item returned (slice 11).

Visual: screenshots read-open 4 frame(s), sha256 9c2a37fb92d50d8c4c9b79a901e095ce2e9ea9681a43d73d07486ecd2c5fcc91, 3e656634597b1097315fcc5cb4826e33d1650b3b2d6ef7a5e1d9507a511e0118, 671ce58b8d4adae69c40ceb32d8688881dcb47039e61aa7e5f22d23a0d822766, ae1c5bff13749800d2a1e78ffbd6b2e6d6d9101ac21978dcd9070ef308dfc2c1, verdict recorded, PNGs deleted

The `encased.png` frame shows the encased cross rig at 1,100,72 with the setblock transcript, the survival switch, "Removed 2 item(s)", "Gave 2 [Andesite Casing]" and the teleport to 2.5,101,72.5; `crank.png` shows the turned crank with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`; `lateral.png` shows the six-way rig with `ccp_speed ... at 1 100 93 rpm=-32 class=rev`; `shear-pin.png` shows the loot/removal phase (survival switch, granted iron pickaxe, removal counterfactual at 0,100,0). All agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-51006974372/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: test red 51002409775, fmt red 51004655599, e2e-failed 51005398024, green 51006974372; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs); single backend: no other backend tried

### Changelog

0.1.11: a sneak wrench click on the plain cross connector destroys it (upstream IWrenchable.onSneakWrenched): the loot is rolled as the wrench-holding player and handed to a survival player's inventory, then the block is removed without a second drop; a creative player gets no drops. The non-sneak click still turns the axis, and the encased variant still strips its casing. 52 unit tests (2 new).

## Slice 14 (0.1.12): the sneak-wrench dismantle of the other junctions

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.9; no open `submit/createconnected-*`
  PR; delivered package at the gate 64,438 B sha256
  `bc9f92fa…cfc2` (manifest 0.1.11; the queued 0.1.9/0.1.10/0.1.11 snapshots were
  never touched) -> next unused version **0.1.12**. `precheck-mod.py` exits 3 for
  a continuation (already ported-partial, registry entry ours), as expected. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice14.log`.
- **Upstream analysis** (clean-room behavioural read; `hlysine/create_connected`
  tag `1.3.4-mc1.21.1`, commit 741c951e; the clone was deleted after the
  findings): `ParallelGearboxBlock` and `SixWayGearboxBlock` extend
  `RotatedPillarKineticBlock` and override no wrench method;
  `KineticBridgeBlock extends DirectionalKineticBlock` overrides only
  `onWrenched` -> PASS; `KineticBridgeDestinationBlock` overrides `onWrenched`
  -> PASS and `onSneakWrenched`, which retargets the click to the still-valid
  source (`stillValid`: source is a `KineticBridgeBlock` facing the
  destination) before calling super. In the Create library `IRotate extends
  IWrenchable`; `IWrenchable.onSneakWrenched` posts a cancellable
  `BlockEvent.BreakEvent`, gives `Block.getDrops` to a non-creative player
  (`placeItemBackInInventory`), calls `spawnAfterBreak` and
  `destroyBlock(pos, false)` and plays the remove sound;
  `RotatedPillarKineticBlock`/`DirectionalKineticBlock` override no sneak
  path. Both gearbox classes also override `getDrops` to map a horizontal
  block to the vertical item variant.
- **Rule (runtime.rs, unit-tested):** `DismantleAction` gained
  `DestroySourceWithDrops`/`DestroySourceWithoutDrops`;
  `is_dismantleable(id)` (the plain cross, both gearboxes and both bridge
  halves); `dismantle_action(block, held, secondary_use, creative,
  destination_source)` - a sneak wrench click on a dismantleable junction is
  a destroy, with drops for survival and none for creative; on a bridge
  destination with a valid source it targets the source instead; the encased
  cross answers `None` (the casing path), as does any other block or click.
- **Glue:** `right_click_block` computes the destination's source with
  `bridge_source_at` (the `stillValid` predicate) and runs the matching arm;
  `dismantle_with_drops` is called on the source for the retarget. `BridgeLink`
  now reuses `bridge_source_at` (same behaviour as before, one predicate).
- **tools/e2e.sh**: slice-14 phase - survival parallel gearbox sneak-destroy
  with the inventory count 0 -> 1; non-sneak wrench click leaves
  `parallel_gearbox[axis=y]` and its relayed pin `rev`; creative six-way
  sneak-destroy with 0 -> 0; bridge destination sneak-wrench taking its source
  with one `kinetic_bridge` item and both halves gone.
- **Red-first (hosted, GitHub Actions):** fmt-only red **51013100270** (two
  rustfmt diffs applied verbatim), then run **51015712655** @ 4a69109:
  fmt `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 54 passed; 2 failed`,
  exactly `runtime::tests::every_junction_inherits_the_sneak_wrench_destroy`
  and `runtime::tests::the_bridge_destination_retargets_a_still_valid_source`;
  e2e skipped by the `needs: ladder` gate.
- **Green (hosted, GitHub Actions):** run **51016995725** @ 15d65aa
  (`https://github.com/AdLf0208/createconnected/actions/runs/51016995725`):
  fmt `EXIT:0`; unit `test result: ok. 56 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**65,690 B**, sha256 `c8c02e60…5736`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the inventory differential, the non-sneak differential,
  the creative no-drop differential and the bridge retarget).
- **In game (same default leg, slice-14 phase):** the survival parallel reply is
  `{"block_before":"createconnected:parallel_gearbox[axis=y]","changed":true,
  "inventory_change":{"createconnected:parallel_gearbox":1}}` (count 0 -> 1);
  the non-sneak reply on the relay rig is `"changed":false` with the block kept
  `[axis=y]` and the pin still `rev`; the creative six-way reply removes it
  with `"inventory_change":{}` (0 -> 0); the bridge destination reply keeps the
  destination at reply time but reads `"inventory_change":
  {"createconnected:kinetic_bridge":1}`, and after the pass both halves are
  `minecraft:air`.
- **Delivered:** `createconnected.hmod` 65,690 B sha256
  `c8c02e606458e8613a83f58dec579e769eaa2bc0354a955227634de92fea5736`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51016995725`.
- **Simplifications recorded:** a non-sneak wrench click does not rotate a
  gearbox's axis (upstream `IWrenchable.onWrenched` over `AXIS`); a horizontal
  gearbox drops itself, not upstream's vertical item variant (not carried);
  no wrench sounds and no `BlockEvent.BreakEvent` cancellation (claim
  protection) is modelled; the bridge halves' non-sneak no-op is upstream-exact
  (both answer PASS).

Visual: screenshots read-open 4 frame(s), sha256 c904fa2f70b6a60a224c361d915df9b03609090a0ad05a96df679dfbf5419212, a7b52a33a04596ecdfa78bc0abe20b54702c49b6235f9c9278cd4a406afa2806, af52bd250c4489b273f3d816ec75eae6268e0a9d0f183d425af6feddc4eee30c, e129ed377ca21e9eb6f86b31398fac68b4e9481831dc0ec64362cc90b3a35f0d, verdict recorded, PNGs deleted

The `crank.png` frame shows the turned crank with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd` and the wheel in the hotbar; `encased.png` shows the encased cross rig at 1,100,72 with the setblock transcript, the survival switch, "Removed 2 item(s)", "Gave 2 [Andesite Casing]" and the teleport; `lateral.png` shows the six-way rig with `ccp_speed ... at 1 100 93 rpm=-32 class=rev`; `shear-pin.png` shows the loot/removal phase (survival, granted pickaxe, removal at 0,100,0). All agree with the parsed assertions and contradict none. Verdict text: `ports/_shared/evidence/createconnected/shots-51016995725/shots-verdict.txt`; manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: fmt red 51013100270, test red 51015712655, green 51016995725; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs); single backend: no other backend tried

### Changelog

0.1.12: the sneak-wrench destroy now covers every junction that inherits upstream `IWrenchable`'s default (the plain cross, the parallel and six-way gearboxes, both bridge halves), not just the plain cross; a bridge destination retargets its still-valid source, so the pair goes with exactly one item. 56 unit tests (4 new).

## Slice 15 (0.1.13): the wrench turn on the gearbox derivatives

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Gate (2026-12-22):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head at dispatch: **0.1.9**; during the slice
  the queued snapshots were published, so the end-of-slice read shows **0.1.12**
  (`c8c02e60…5736`, the exact package delivered at dispatch) and 0.1.11 above
  the older records; no open `submit/createconnected-*` PR; GitLab project
  89912220 scanned at the start: no open createconnected MR (its `main` has no
  `mods/createconnected.toml`, 404). Delivered package at the gate: 65,690 B
  sha256 `c8c02e60…5736` (manifest 0.1.12, queued for publication; the queued
  0.1.10/0.1.11/0.1.12 changelogs were never touched) -> next unused version
  **0.1.13**. `precheck-mod.py` exits 3 for a continuation (already
  `ported-partial`, registry entry ours), as expected. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice15.log`.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`:
  `com/hlysine/create_connected/content/parallelgearbox/ParallelGearboxBlock.class`,
  `.../sixwaygearbox/SixWayGearboxBlock.class` and
  `.../kineticbridge/KineticBridgeBlock.class` exist; the wrench path itself is
  Create's library (`IWrenchable`), not the jar.
- **Upstream rule** (clean-room behavioural reads recorded in slices 12-14;
  re-used here): `IRotate extends IWrenchable` and
  `RotatedPillarKineticBlock` inherits `IWrenchable.getRotatedBlockState` over
  `AXIS` (the pillar axis turned 90 degrees around the clicked face's axis; a
  click on the block's own axis keeps it). `ParallelGearboxBlock` and
  `SixWayGearboxBlock` override no wrench method. `KineticBridgeBlock` and
  `KineticBridgeDestinationBlock` override `onWrenched` -> PASS, so a
  directional block never turns.
- **Rule (runtime.rs, unit-tested):** `is_wrench_turnable(id)` (the cross
  family and the two pillar gearboxes; the bridge pair excluded) and
  `wrench_action` now uses it instead of `is_cross_like` - the turn arithmetic
  (`wrench_axis`) is unchanged from slice 12. One new test
  (`a_wrench_turns_the_gearboxes_too`: y->z east, z->x up, own axis kept,
  sneak/none, stick none, both bridge halves none); **57 unit tests**.
- **Glue:** no logic change - `right_click_block` already reads the clicked
  block's `axis` and writes the turned one with `set_block_property` (the
  `parallel_gearbox`/`six_way_gearbox` blocks declare `axis`); only the
  comment now names the gearboxes. The `block_changed` re-solve already covers
  the junction ids, so the relay follows the turn.
- **tools/e2e.sh:** new slice-15 phase at (5,100,32) and (10,100,34): the
  east pin relays rev before the turn; the own-axis top-face click replies
  `changed:false` and keeps `axis=y` (it runs before the pin above exists, so
  the aim ray is clear); then the axis-face pin is placed and stays stop; an
  east click turns y -> z and that pin relays rev; a second east click turns z
  -> y and the pin drains; a stick click changes nothing; a six-way `[axis=z]`
  clicked up reads `axis=x`. The harness also turns `mob_griefing` off (see the
  red run below) and reads the rule back.
- **Red-first (hosted, GitHub Actions):** run **51022653704** @ `59adf87`: fmt
  `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 56 passed; 1 failed`, exactly
  `runtime::tests::a_wrench_turns_the_gearboxes_too`; e2e skipped by
  `needs: ladder`.
- **Intermediate red kept honestly:** run **51025568902** @ `67b31e1`: ladder
  success (package x2 identical 66,211 B `a90ed47e…`, `CHECK_EXIT=0`,
  `FITS_EXIT=0`) but e2e `EXIT:1` at the pre-existing slice-12 rig:
  `FAIL: expected state at 1,100,76 to contain 'createconnected:cross_connector[axis=y]' (wrench rig cross placed), got: 'minecraft:air'`.
  The setblock succeeded (`Changed the block at 1, 100, 76`) and no command line
  touches that block afterwards; the rig sits on the End's central island where
  the ender dragon flies, and the pin's source
  (`game/mobs/dragon/walls.rs`) destroys blocks that are not
  `#dragon_immune` when `canEntityGrief` allows it - and `can_entity_grief`
  reads the `mob_griefing` gamerule
  (`game/mobs/creatures/mod.rs`). The exact fly-through is not in the 120-line
  failure dump, so the mechanism is proven from the pin's source, not from the
  incident; the harness now sets `gamerule mob_griefing false` and asserts the
  read-back (a `ctl command` answers ok even when a rule is refused). This is a
  harness fix, not a product change.
- **Green (hosted, GitHub Actions):** run **51034005298** @ `e0aafe3`
  (`https://github.com/AdLf0208/createconnected/actions/runs/51034005298`):
  fmt `EXIT:0`; unit `test result: ok. 57 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**66,211 B**, sha256 `a90ed47e…b13a`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`SDK_PIN=7ec3f5b…`, `7ec3f5b  made for`); e2e default `PASS` + `EXIT:0`;
  inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the axis before/after differential, the pin relay
  differential and the own-axis/stick controls).
- **In game (same default leg, slice-15 phase):** own-axis up click
  `{"block_before":"…parallel_gearbox[axis=y]","state":"…[axis=y]","changed":false}`;
  east click `y -> z` `changed:true` and the pin above
  `createconnected:shear_pin[axis=y,speed=rev]` (it was `stop`); second east
  click `z -> y` and the pin drains to `stop`; stick click `changed:false`
  keeping `axis=y`; `six_way_gearbox[axis=z]` up click reads
  `six_way_gearbox[axis=x]`; `mob_griefing: '{"chat":["Game rule mob_griefing is currently set to false"],"ok":true}'`.
- **Delivered:** `createconnected.hmod` 66,211 B sha256
  `a90ed47edf8777a364a831dd02e1065ddbb7abd18db270c52bfad073f289b13a`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51034005298`
  (`SHOT_GATE=PASS frames=5`).
- **Simplifications recorded:** none new - the bridge pair's non-turn is
  upstream-exact (`onWrenched` PASS), and the six-way's 0.5x/2x magnitude stays
  not modelled (the pin carries a speed class, not an rpm).

Visual: screenshots read-open 5 frame(s), sha256 9f50daae392a810df661ec5e1def1bd20f4ae8dda0f5481a18aa52b0c7f72c04, 5e3a36a93e3cf8cdc40161d16ae267abefd411e829ba1f964d9422a933301073, 1f3ac91a6dab65ceca940b6023b0f4a7d2559b569cc6ac6d740f4ee1e00ea3f2, fed3d4d8e174b9b516fc0568c305d7cf28f9b3c2076676a99b7d28b0ace95519, b8c46863670c95a87f770f966aafb38ecef0b2af04b891f419bd815ac836f49a, verdict recorded, PNGs deleted

The `gearbox-turn.png` frame shows the parallel gearbox at 5,100,32 seen from
the east with the west shaft behind it, the wrench in the hotbar, the teleport
and the `Changed the block at 5, 101, 32` line (the pin above); `crank.png`
shows the turned crank with `ccp_speed createconnected:shear_pin at 1 100 50
rpm=32 class=fwd`; `encased.png` shows the encased cross rig with the survival
switch, "Removed 2 item(s)", "Gave 2 [Andesite Casing]" and the teleport;
`lateral.png` shows the six-way rig with `ccp_speed ... at 1 100 93 rpm=-32
class=rev`; `shear-pin.png` shows the loot/removal phase (survival switch,
granted pickaxe, the removal counterfactual at 0,100,0). All five agree with
the parsed assertions and contradict none. Verdict text:
`ports/_shared/evidence/createconnected/shots-51034005298/shots-verdict.txt`;
manifest with the same hashes beside it.

CI: backend=github (push-triggered branch runs on test/github-actions-createconnected, runner_label=ubuntu-24.04: red 51022653704, e2e-failed 51025568902, green 51034005298; no dispatch ROUTE_DECISION this slice because prepare's push triggered the runs); single backend: no other backend tried

### Changelog

0.1.13: the non-sneak wrench turn now covers the pillar gearbox derivatives
(parallel and six-way gearboxes) exactly as it covers the cross family
(upstream IRotate extends IWrenchable, RotatedPillarKineticBlock inherits the
AXIS turn): a click on another face turns the axis 90 degrees, a click on the
block's own axis keeps it, and the relay follows the turn. The bridge pair
answers PASS upstream and never turns. 57 unit tests (1 new). Harness: the
End's dragon griefing is turned off (asserted) after it emptied a rig on run
51025568902.

## Slice 16 (0.1.14): the vertical gearbox item variants and their drop mapping (pin re-cut to c666da0)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development,
systematic-debugging, verification-before-completion;
BeautifulRust/rust-best-practices

- **Pin re-cut (2026-12-23):** campaign pin Horizon
  `c666da0ce8ba97d5542e9d321d40f9df10455e29` + mixins
  `4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3.
  `ports/tools/repin-port.sh createconnected --check` is green (`[native]
  horizon -> c666da0`, mixins `4b21053b` unchanged, `.horizon/sdk`
  build/api/sdk.json/surface.json current). Every earlier package was frozen at
  the old pin; this slice re-cuts and builds at c666da0.
- **Gate (2026-12-23):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.13 (`a90ed47e…b13a`, the delivered
  package), no open `submit/createconnected-*` PR -> next unused version
  **0.1.14**. Delivered package at the gate: 66,211 B sha256 `a90ed47e…b13a`
  (the 0.1.13 build), manifest re-cut to 0.1.14.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`: the vertical parallel/six-way gearboxes exist as item
  models only (no blockstates, no loot tables, no separate blocks); the
  gearbox loot tables drop the gearbox's own item.
- **Upstream analysis (clean-room behavioural read; `hlysine/create_connected`
  tag `1.3.4-mc1.21.1`, commit 741c951e):** `ParallelGearboxBlock.getDrops` /
  `SixWayGearboxBlock.getDrops` map a horizontal block (`AXIS` x or z) to the
  matching vertical item variant and leave a vertical block (`axis=y`) with
  the loot table's own item; the vertical items are `BlockItem`s of the same
  blocks (placing one places the gearbox).
- **Rule (runtime.rs, unit-tested):** `vertical_gearbox_variant(id, axis)` -
  the parallel or six-way gearbox on `x`/`z` answers its vertical item id, `y`
  or any other block answers `None`. One new test
  `a_horizontal_gearbox_drops_its_vertical_item` proves both gearboxes as an
  axis pair plus the cross/pin controls.
- **Glue:** `register` records each gearbox's (block id, own item key,
  vertical item key) in the core; the `block_drops` hook (`HookId::BlockDrops`)
  rebuilds a matching drop's stack as the vertical item keeping its count (the
  position, motion and pickup delay stay the event's).
- **Content:** two items (`vertical_parallel_gearbox`,
  `vertical_six_way_gearbox`, `minecraft:iron_ingot` template with `block` =
  the gearbox), item models, lang and the creative tab;
  `tools/gen_assets.py --check` clean (46 generated files).
- **Harness:** the slice-16 `drop_pair` phase breaks each gearbox on both axes
  in survival with the iron pickaxe from a cleared inventory, the player
  standing on the block over a floor: horizontal -> vertical count 1 / own 0,
  vertical -> own 1 / vertical 0 (the axis pair is the fail-capability), and
  the vertical item places its gearbox. `SELFTEST=gearboxdrop` inverts the
  parallel x expectation.
- **Pin-change harness fixes (same slice, recorded honestly):**
  - c666da0 derives `SimpleWaterloggedBlock` from a content-declared
    `waterlogged` (`declared_waterlogged` in `mod_content/block_rules.rs`), so
    the port's manual bucket pair is retired: `right_click_block` passes a
    bucket click to the engine (decided by `bucket_action`), and the now-unused
    `replace_hand` helper is gone. Red 51353136171 read `waterlogged=true`
    after a drain.
  - the bucket pair then ran in creative, where `ItemUtils.createFilledResult`
    keeps the held bucket and `bucket_emptied` keeps the poured one (red
    51357203546 read `speed=fwd` on the fill); the phase now runs in survival
    on a floor, selects the water bucket by id, and switches back to creative.
  - the removal assertion uses a real pickaxe break: an absolute `/setblock
    air` no longer routes through the removal replacement (red 51370487014
    read `minecraft:air`).
  - the survival craft leg gets a floor and a fixed standing spot: run
    51379914673 found the player dead at the 2x2 take (`screen: dead`).
- **Red-first (hosted, GitHub Actions):** **51348599920** @ `e173b5a`: fmt
  `EXIT:0`; unit `EXIT:101` - 58 passed, exactly
  `runtime::tests::a_horizontal_gearbox_drops_its_vertical_item` failed; e2e
  skipped by `needs: ladder`. Earlier reds kept honestly: 51343019496 @
  `fa53cc77` (e2e: the loot tables with `minecraft:block_state_property`
  refused at data load - the approach was replaced by the code hook),
  51350121880 @ `bf9b330` (fmt: a doc table row lost its `//!`), 51352005304
  @ `859e460` (fmt: one line split), 51353136171 @ `0c5a027` (ladder green;
  e2e red at the drain read), 51357203546 @ `81034ca` (e2e red at the fill),
  51370487014 @ `38a5336` (e2e red at the removal), 51374658609 @ `50eb96f`
  (e2e red at the drop pickup), 51379914673 @ `617f476` (e2e red at the craft).
- **Green (hosted, GitHub Actions):** run **51383611872** @ `db7fe58`
  (`https://github.com/AdLf0208/createconnected/actions/runs/51383611872`):
  fmt `EXIT:0`; unit `test result: ok. 59 passed; 0 failed` `EXIT:0`; clippy 0
  warnings `EXIT:0`; package built twice `BUILD_CMP=identical` (**69,829 B**,
  sha256 `ce4ad40b…9910`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`SDK_PIN=c666da0…`);
  e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1`
  naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false`; `SHOT_GATE=PASS frames=6`.
- **SELFTEST=gearboxdrop (the family's own inverted leg):** run **51386815907**
  @ `db7fe58`, dispatched by hand (`gh workflow run … -f
  selftest_name=gearboxdrop`; `gh-slice.sh dispatch` reuses the push-triggered
  twin for the sha, so it cannot select the input): e2e-selftest log `FAIL:
  SELFTEST inverted drop count: expected 0 vertical item from
  createconnected:parallel_gearbox[axis=x], got 1 (selftest: must fail)` +
  `EXIT:1`; the workflow accepted the expected failure (run conclusion
  success).
- **Delivered:** `createconnected.hmod` 69,829 B sha256
  `ce4ad40bd50cb2b54aaba183be733f7a842d0b70d3d6a545765bed2628349910`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51383611872`.

Visual: screenshots read-open 6 frame(s), sha256 cbb85d8c4703af60de868eed23ee3e9926c1fd9f86927b83a3d22ca03bfcb8ae, c463b1aa278c400f547801efc3c420926cca85e3c3f298e7d70e47a113dd8cbf, beb686041c6a911583ed8b51cefcfb4eb514fe9546073855cae6441e6863930b, 4af7ed908bfb59491d6c413377d8b5debb6703ae2cd39259329ab3b0765bf168, af2f53cde7a770ab0d361e349b13424f6835df43a563780d68a27f7de7cdff7c, 0af1016800f08a22d6e83bed7516512f229054745effe8b1759a6e2577ca1918, verdict recorded, PNGs deleted

The frames (`crank`, `encased`, `gearbox-drop`, `gearbox-turn`, `lateral`,
`shear-pin`) were each read-open against the parsed assertions of the same
default leg; all agree and none contradicts. `gearbox-drop.png` shows the
drop-phase transcript and the placed vertical-variant gearbox; `gearbox-turn.png`
the turned parallel gearbox with the pin above; `lateral.png` the six-way rig
with `ccp_speed ... rpm=-32 class=rev`; `crank.png` the turned crank with
`rpm=32 class=fwd`; `encased.png` the encased cross rig with the casing give;
`shear-pin.png` the survival loot/removal phase. Verdict text:
`ports/_shared/evidence/createconnected/shots-51383611872/shots-verdict.txt`;
manifest with the same hashes beside it.

CI: backend=github (push-triggered branch run 51383611872 on test/github-actions-createconnected, runner_label=ubuntu-24.04; no dispatch ROUTE_DECISION for it because prepare's push triggered it - the gearboxdrop SELFTEST run 51386815907 was dispatched by hand); single backend: no other backend tried

### Changelog

0.1.14: the two vertical gearbox item variants are carried as items of the
same gearbox blocks, and upstream's `getDrops` mapping is implemented through
the `block_drops` hook: a horizontal gearbox (`axis` x or z) drops its vertical
variant, a vertical one drops itself. 59 unit tests (2 new: the drop mapping
and the placement view's player/directional-placer source). Pin re-cut to
c666da0. Harness: the waterlogged bucket pair follows the engine's
`SimpleWaterloggedBlock` semantics at this pin, the removal assertion is a real
break, and the survival craft leg stands on a floor.

## Slice 17 (re-check only; 0.1.14 delivered, no bump): the encased cross clone item at c666da0

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + mixins
  `4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3. The
  manifest was already re-cut at c666da0 (slice 16), so no re-cut ran here.
- **Gate (2026-12-23):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.14 (sha256 `ce4ad40b…9910`, the
  delivered package) and no open `submit/createconnected-*` PR; the next unused
  version would be 0.1.15. Delivered package at the gate: 69,829 B sha256
  `ce4ad40b…9910` (manifest 0.1.14).
- **The three assigned rows re-checked at parent `create_reborn` 0.1.38
  (read-only):** `grep -rn brake ports/create_reborn/{src,data}` = 0 hits;
  `stress_impact|StressImpact|consumer|overstress` = 2 hits, both comments
  (`src/runtime.rs:484`, `src/lib.rs:1102`), and the `Kind` enum has no
  consumer variant; the `mechanical_saw` is landed (10 hits) but
  `register_recipe_type` = 0 hits, so an addon still cannot add a cutting
  recipe and the pin can never be its output. Both rows keep their exact
  symbols:
  - brake/overstress: `blocked(parent-surface: create_reborn stress consumer/overstress model)`
  - shear-pin cutting recipe: `blocked(parent-surface: create_reborn:mechanical_saw)`
- **The assigned clone item is `blocked(clone-face-not-in-hook)`.** Upstream
  `EncasedBlock.getCloneItemStack` answers the casing unless the hit face lies
  on the block's rotation axis (the clean-room read recorded in slice 11). At
  this pin the face never reaches the hook that decides the picked stack:
  - `CloneItemStackEvent` carries `dimension, pos, block, state, include_data`
    only (`generated/mod_api_generated.rs:18456-18462`;
    `horizon-mod-vocab/src/hooks/clone_item_stack.rs`);
  - the deciding call is `acting_clone_stack(pos, include_data)`
    (`game/blocks/block_items.rs:269-273`), reached from the
    `PickItemFromBlock` packet, whose fields are `pos` and `include_data`
    (`game/network/remote/mod.rs:2346-2349`);
  - `player_pick_item`, the other server-side pick hook, carries `player, name,
    from_entity, pos, entity_id, cancelled` - no face and no stack replacement;
  - the only hook with the face is `client_pick` (the crosshair target's
    `BlockHit.face`), but in the remote path its stack is ignored: "The stack
    is the server's to decide here, so a set stack is ignored"
    (`game/network/remote/mod.rs:2328-2329`). Every world uses that path,
    single-player included: `connect_local` joins "single player's integrated
    server through memory" (`game/interface/developer_launch.rs:39-44`) and
    `self.remote = Some(Remote {...})` is set on join
    (`game/network/remote/connection.rs:357`); `horizon-ctl` never passes
    `--developer-single-player`, the only flag that changes it.
- **TDD attempt (recorded honestly):** the pure rule, its five unit tests and a
  slice-17 e2e phase were written first, and the red run **51405952730**
  (@ df1d804) measured them against stubs: fmt `EXIT:0`; unit
  `test result: FAILED. 59 passed; 5 failed` - exactly the five new tests
  (`a_perpendicular_face_picks_the_casing_and_the_axis_face_the_cross`,
  `the_brass_encased_cross_picks_the_brass_casing`,
  `a_pick_without_a_face_keeps_the_casings_default`,
  `a_face_normal_names_its_axis`, `an_axis_parses_from_its_state_value`);
  e2e skipped by `needs: ladder`. Measuring the pin then showed that the face
  branch cannot be expressed, so the slice stopped instead of shipping a
  knowingly wrong branch: no green run was made and no version was spent.
- **Tree restored:** `src/lib.rs` (sha256 `8b29fb96…e355`) and `src/runtime.rs`
  (`4fad8bcd…beb`) were restored from the delivered 0.1.14 package, the e2e
  phase was removed, and both manifests stay 0.1.14.
  `verify-sdk-package.py createconnected` exits 0 (package matches the tree,
  59 tests, clippy 0 warnings). The test branch still carries the red commit;
  the next slice's `gh-slice.sh prepare` force-pushes it.
- **Evidence:** this section; the SDK/pin cites above;
  `ports/_shared/evidence/createconnected-topup/gate-slice17.log`;
  `ports/_shared/evidence/github-actions-probes/createconnected/run-51405952730/`.

Visual: headless (blocked(clone-face-not-in-hook): evidence-only slice, no in-game leg ran - the pick's hit face never reaches the deciding hook at this pin and no product change was made), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full run=51405952730 was the TDD red ladder only; the gap measurement stopped the slice, no green run); single backend: no other backend tried

## Slice 18 (0.1.15): the bridge source's blocked-front destroy with drops

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + mixins
  `4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3. The
  manifest was already at c666da0 (slice 16 re-cut it), so no re-cut ran here
  (never double-bump).
- **Gate (2026-12-23):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.14 (sha256 `ce4ad40b…9910`, the
  delivered package) and no open `submit/createconnected-*` PR -> next unused
  version **0.1.15**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice18.log`.
- **Jar/upstream analysis** (clean-room behavioural read; `hlysine/create_connected`
  tag `1.3.4-mc1.21.1`, commit 741c951e; the checkout was deleted after the
  findings): `KineticBridgeBlock.tick` (a scheduled tick, one tick after
  `onPlace`): when the position in front is not the required destination state
  and cannot be replaced, it calls `pLevel.destroyBlock(pPos, true)` - the
  source is destroyed **with its loot**, which spawns as item entities; a
  replaceable front instead gets the destination written
  (`setBlockAndUpdate`). `KineticBridgeBlock.onRemove` takes the destination
  without a second drop.
- **Rule (runtime.rs, unit-tested):** `BridgeFrontAction { Keep,
  MakeDestination, DestroySourceWithDrops }` and
  `bridge_front_action(front_is_wanted, front_usable)`. One new test
  `a_blocked_bridge_front_destroys_its_source_with_drops` asserts all four
  combinations (the wanted destination wins, a usable front makes the
  destination, a blocked front destroys with drops).
- **Glue:** `sync_bridge_source` runs the rule; `DestroySourceWithDrops` calls
  `LevelRef::destroy_block(host, pos, true, None, false)` (the pin's one level
  drop path: loot and block-drop hooks, spawning item entities, empty hand, no
  collecting) instead of the previous drop-free `remove_block`. The
  destination's own removal stays drop-free (upstream `onRemove`).
- **Harness:** the slice-18 phase at (10,100,60)/(11,100,60) and the control at
  (10,100,65): stone at the destination position, then a source facing east.
  The source goes and the picked-up drop reads 1 in the inventory; the control
  keeps its source, makes its destination and drops nothing - the differential
  that a constant answer fails. Frames are captured in the same default leg
  (`bridge-blocked.png`).
- **Two harness robustness fixes (recorded honestly, no product change):**
  - run 51429133930: the pickup assertion read 0 although the source went.
    The phase now logs `ctl entities 8` and then walks over the drop with
    `ctl collect 8`, so the drop's existence and its pickup are each evidenced
    (the green run shows `tracked.items: 1` before the pickup).
  - run 51435437964: the slice-7 dry crank place failed with `no visible face
    to place ... it needs a solid neighbour in reach`. The dry control target
    is now boxed in stone exactly like the water case, so the aim cannot
    depend on incidental geometry; the slice-16 vertical-gearbox place also
    gets a deterministic stance and floor.
- **Red-first (hosted, GitHub Actions):** run **51426608655** @ `d95032c`:
  fmt `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 59 passed; 1 failed`,
  exactly `runtime::tests::a_blocked_bridge_front_destroys_its_source_with_drops`;
  e2e skipped by `needs: ladder`.
- **Intermediate reds kept honestly (e2e only, ladder green each time):**
  51429133930 (pickup count), 51432848593 (the slice-16 place's aim),
  51435437964 (the slice-7 dry place's aim).
- **Green (hosted, GitHub Actions):** run **51440690311** @ `2356a04`
  (`https://github.com/AdLf0208/createconnected/actions/runs/51440690311`):
  fmt `EXIT:0`; unit `test result: ok. 60 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**70,603 B**, sha256 `d72ce380…babeff`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`c666da0  made for`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1`
  leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the before/after inventory differential and the
  valid-destination control); `SHOT_GATE=PASS frames=7`.
- **In game (same default leg, slice-18 phase):** the blocked source at
  10,100,60 reads `minecraft:air` after its tick; `ctl entities 8` shows
  `tracked.items: 1`; the inventory kinetic_bridge count reads 1. The control
  source at 10,100,65 stays `createconnected:kinetic_bridge[facing=east]`,
  its destination 11,100,65 reads
  `createconnected:kinetic_bridge_destination[facing=east]` and the count
  stays 1 (nothing new dropped).
- **Delivered:** `createconnected.hmod` 70,603 B sha256
  `d72ce3800df7601a2b441c54a15a808eafb5e2e2084bba2f53f03d675ababeff`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51440690311`.

Visual: screenshots read-open 7 frame(s), sha256 0bd07b0ac1825ca6177a605146946c25aa32f23a729b8ffee12548952f8571cc, 3d14d3da7e968c117a48c1adca069f5c93137d301bb7587c370d6c9c4352e81e, 69588136309a2598fcb79cd0a2465e15afcaa2f4142fd44696f44fd7b5ba089e, 73f140798ff6434c857cba47bf8973eef72bd6b1bc0a69f0cc2ea43a60ad7d92, 5e983b44a37370d75faaa32310be64de45f52f786b9260f83d4bfb724fc776ae, db99b6a6bf79a73ded01e36aaf5d4219428e3abea0235a5087c796b7e784df97, 4bf3917ade85d66cd381c7ff69406cdb1160e90c943079b86d278fa779a5ec01, verdict recorded, PNGs deleted

The frames (`bridge-blocked`, `crank`, `encased`, `gearbox-drop`, `gearbox-turn`,
`lateral`, `shear-pin`) were each read-open against the parsed assertions of the
same default leg; all agree and none contradicts. `bridge-blocked.png` shows
the slice-18 transcript (the setblocks at 11,100,60 / 10,100,60 / 10,100,65 and
the teleports; the two "Could not set the block" lines are the redundant floor
setblocks over the existing y=99 fill) with the survival hotbar empty - the
picked-up bridge is in the main inventory, not the HUD. `crank.png` shows the
turned crank with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32
class=fwd`; `encased.png` the encased cross rig with the casing give;
`gearbox-drop.png` the placed vertical gearbox; `gearbox-turn.png` the turned
parallel gearbox with the pin above; `lateral.png` the six-way rig with
`rpm=-32 class=rev`; `shear-pin.png` the loot/removal phase. Verdict text:
`ports/_shared/evidence/createconnected/shots-51440690311/shots-verdict.txt`;
manifest with the same hashes beside it.

CI: backend=github (push-triggered branch run 51440690311 on test/github-actions-createconnected, runner_label=ubuntu-24.04; no dispatch ROUTE_DECISION this slice because prepare's push triggered the run); single backend: no other backend tried

### Changelog

0.1.15: upstream `KineticBridgeBlock.tick` carried - a bridge source whose
destination position is blocked (neither the wanted destination nor
replaceable) is destroyed with `destroyBlock(pos, true)`, so its loot drops as
item entities and can be picked up, instead of the previous silent drop-free
removal; a free front still makes its destination. `bridge_front_action` is
the pure rule (`BridgeFrontAction`), proved by one new unit test (60 total).
Harness: the dry crank control is boxed in stone and the vertical-gearbox
place has a deterministic stance; the bridge phase collects its drop
explicitly.

## Slice 19 (0.1.16): the bridge's wrong-facing destination destroys its source (pin re-cut to ee172b7 / game 26.4.1)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Pin re-cut (2026-12-24):** campaign pin is Horizon
  `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + mixins
  `4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, game **26.4.1**.
  `ports/tools/repin-port.sh createconnected --apply` moved `[native] game 26.3 ->
  26.4.1`, `horizon c666da0 -> ee172b7`, staged `.horizon/sdk/` from
  `ports/_shared/sdk/ee172b7/` and left the version at `0.1.16` (never double-bump).
- **Gate (2026-12-24):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Registry `main` head: 0.1.15 (sha256 `d72ce380…babeff`, the
  delivered package), no open `submit/createconnected-*` PR (GitHub) and no open
  createconnected MR (GitLab project 89912220, its `main` has no entry, 404) ->
  next unused version **0.1.16**. Log:
  `ports/_shared/evidence/createconnected-topup/gate-slice19.log`.
- **Upstream rule** (clean-room behavioural read; `hlysine/create_connected` tag
  `1.3.4-mc1.21.1`, commit 741c951e): `KineticBridgeBlock.tick` compares the
  front with the required destination by whole state (id AND facing); a
  destination half facing elsewhere is neither wanted nor replaceable (a
  destination is a solid block), so the source is destroyed with
  `destroyBlock(pos, true)` - exactly like any other blocked front - and the
  wrong-facing destination removes itself on its own tick (`setBlockAndUpdate(air)`)
  with no second drop.
- **Rule (runtime.rs, unit-tested):** `BridgeFront { Wanted, WrongDestination,
  Replaceable, Occupied }` and `bridge_front(front_is_destination,
  front_is_wanted, front_replaceable)`; `bridge_front_action(BridgeFront)` maps
  `Wanted -> Keep`, `Replaceable -> MakeDestination`, `WrongDestination |
  Occupied -> DestroySourceWithDrops`. The slice-18 two-bool `bridge_front_action`
  was replaced by the typed classification (the previous `is_destination || free`
  correction path is gone). One new test
  `a_wrong_facing_bridge_destination_destroys_its_source` (61 total); the
  slice-18 test `a_blocked_bridge_front_destroys_its_source_with_drops` now
  drives the new `bridge_front` inputs.
- **Glue:** `sync_bridge_source` computes `runtime::bridge_front(is_destination,
  front_state == Some(wanted), free)` and runs the matching action; the
  `DestroySourceWithDrops` arm is unchanged (slice 18's `LevelRef::destroy_block(host,
  pos, true, None, false)`), the `MakeDestination` arm is reachable only for a
  replaceable front. The destination's own removal stays drop-free.
- **Harness (slice 19 phase, tools/e2e.sh):** in survival from a cleared inventory
  the rig is placed at 10,100,60: a `kinetic_bridge[facing=east]` source first
  makes its `[facing=east]` destination at 11,100,60 (both asserted), then the
  destination is rewritten in place to
  `kinetic_bridge_destination[facing=north]`; after 60 ticks both 10,100,60 and
  11,100,60 read `minecraft:air` and the picked-up `createconnected:kinetic_bridge`
  count is exactly 1 (the source's `destroyBlock(pos, true)` drop; the destination
  drops nothing). Differential: the same source at 10,100,75 with the correct
  `[facing=east]` destination keeps both halves and the count stays 1. Frame
  `bridge-wrong-facing.png` is captured in the same default leg.
- **Harness robustness fixes (recorded honestly, no product change):**
  - the y=99 stone floor `fill` is now retried up to 8 times and read back
    (`block_at 0 99 0` and `block_at 10 99 60` must be `minecraft:stone`), failing
    loudly if it never lands: on run 51472205941 both fills were refused ("That
    position is not loaded") and the crank placements at 5,100,59 later failed
    with `no visible face to place ... it needs a solid neighbour in reach`
    (also observed on run 51605074607's first attempt: the fill failed and the
    crank at 5,100,59 had no solid neighbour - both are the same missing floor);
  - the ender dragon is killed at launch (`kill @e[type=minecraft:ender_dragon]`)
    and its absence asserted via `ctl entities 256 minecraft:ender_dragon`
    (`ender dragons left after kill: 0`): run 51605074607's survival player was
    killed at the pin-B loot break ("the player died ... killed by Ender Dragon
    using magic"), a world hazard unrelated to the slice.
  - `tools/e2e.sh` defaults now name the new pin paths (`horizon-ee172b7` ctl,
    `ee172b7` e2e cache, `26.4.1` resources).
- **Red-first (hosted, GitHub Actions):** the TDD red was run **51453960319** @
  `17a50af` (c666da0-era tree, kept honestly): fmt `EXIT:0`; unit `EXIT:101` -
  `test result: FAILED. 60 passed; 1 failed`, exactly
  `runtime::tests::a_wrong_facing_bridge_destination_destroys_its_source`
  (`left: Replaceable right: WrongDestination`); e2e skipped by
  `needs: ladder`. Earlier compile red 51452825837 (a stale `set_block` call
  taking `BridgeFront` instead of `[i32; 3]`, fixed in the same commit chain) and
  the slice-18 red 51426608655 (`59 passed; 1 failed`) are kept in the probe
  tree. On the re-cut tree the same test is green in the hosted ladder below.
- **Intermediate reds kept honestly (ladder green each time):**
  - **51472205941** @ `29d7c0b` (c666da0, e2e): failed at the pre-existing crank
    place at 5,100,59 (`no visible face` - the y=99 fill had been refused, see
    above); ladder green (61 tests, package 71,375 B sha256 `ce4b2c75…49d8`,
    check/fits `EXIT:0`).
  - **51605074607** @ `4087a1a` (first ee172b7 / 26.4.1 run): ladder green
    (61 tests, package 71,443 B sha256 `595853de…b9ab`, check/fits `EXIT:0`,
    `FITS_EXIT=0` ee172b7); e2e `EXIT:1` - the slice-19 phase passed in full
    (`OK the wrong-facing destination destroyed its source: minecraft:air`,
    `OK the wrong-facing destination removed itself: minecraft:air`,
    `kinetic_bridge in the inventory after the wrong-facing destroy: 1`,
    `OK the correct destination keeps its source`, `OK the correct destination
    stays`, `... correct-destination differential: 1`), then the survival player
    was killed by the Ender Dragon during the pin-B loot break
    (`raw break reply: {"error":"the player died","pos":[1,100,5]}`,
    `FAIL: expected exactly 1 shear pin from its loot table, break dropped 0`).
    The dragon kill + assertion was added to the harness.
- **Green (hosted, GitHub Actions):** run **51608954220** @ `27470fc`
  (`https://github.com/AdLf0208/createconnected/actions/runs/51608954220`,
  branch `test/github-actions-createconnected`, runner `ubuntu-24.04`,
  `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`): fmt
  `EXIT:0`; unit `test result: ok. 61 passed; 0 failed` `EXIT:0`; clippy
  `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`
  (**71,443 B**, sha256 `595853de9856f1b38792c7a5e3a0556b7b65fc6255e7743cdf9cae0d4dc8b9ab`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`SDK_PIN=ee172b7b26…`); e2e default `PASS` +
  `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed
  `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]`
  against the inverted `waterlogged=false` (the global SELFTEST leg exits at
  the first inverted assertion, as in every prior slice; this phase's own
  fail-capability is the wrong-facing-destroy vs correct-destination
  differential and the exactly-one drop count);
  `SHOT_GATE=PASS frames=8`.
- **In game (same default leg, slice-19 phase):** `floor: y=99 stone read back on
  fill attempt 1`; `ender dragons left after kill: 0`; the source placed for the
  wrong-facing rig reads `createconnected:kinetic_bridge[facing=east]`; its
  destination was made `createconnected:kinetic_bridge_destination[facing=east]`;
  after the rewrite to `[facing=north]` both 10,100,60 and 11,100,60 read
  `minecraft:air`; `ctl entities 8` shows `tracked.items: 1` (the
  `createconnected:kinetic_bridge` drop at 11.09,100,61.38); the inventory count
  is 1; the correct-destination differential at 10,100,75 keeps
  `createconnected:kinetic_bridge[facing=east]` and
  `createconnected:kinetic_bridge_destination[facing=east]` and the count stays 1.
- **Delivered:** `createconnected.hmod` 71,443 B sha256
  `595853de9856f1b38792c7a5e3a0556b7b65fc6255e7743cdf9cae0d4dc8b9ab`,
  deployed by `gh-slice.sh mirror` from `hmod-package-51608954220`.
- **Coverage:** the kinetic_bridge row now records the wrong-facing destroy; the
  clone-item face stays `blocked(clone-face-not-in-hook)` (re-checked at
  ee172b7: `CloneItemStackEvent` still carries `dimension, pos, block, state,
  include_data` only, `api-source/crates/horizon-mod-vocab/generated/mod_api_generated.rs:19846-19852`;
  the `block_clone_item` hook is named in `hooks/block_clone_item.rs` notes but
  is not a stamped hook in `surface.json` - 0 `hook:block_clone_item` entries;
  `client_pick` still ignores a stack on the remote path); brake/overstress and
  the shear-pin cutting recipe stay blocked (parent `create_reborn` still has 0
  `register_recipe_type`, 0 `brake`, and no stress consumer).

Visual: screenshots read-open 8 frame(s), sha256 92da9d02596a8e7b725e3452e6c08318bb9d5dc8ffe145e1990bb3610a1711a5, a523dffc371ac9d412bd268f49e7098b3eaf49564f1395967e9a63aa391129d7, 0ed2ec023d4b543ec2bac0cb22dab946b72cdf13d4f2fdefa12271ac175add98, 26da076f34231d096c0d156ba3cae5ef6c0a185adf33a401956c7b98ec936dca, 04ef46634ff7d235f06b4be546bf6115c5869507db2ad6f365a9c2f7fe1ecd7b, 684a57cba01ae263fcae3f8902daf520fbbbe1b9845254b2178c3f2558f58252, cebc2ce73ba643be4b150bf3b2b431c459329d5c7d609398d23d932c384d0611, 5fbe0ba02ea80b00bc6d194c8e845d64fda58ba1da0510e575e07f51a3c8e336, verdict recorded, PNGs deleted

The eight frames (`bridge-wrong-facing`, `bridge-blocked`, `crank`, `encased`,
`gearbox-drop`, `gearbox-turn`, `lateral`, `shear-pin`) were each read-open
against the parsed assertions of the same default leg; all agree and none
contradicts. `bridge-wrong-facing.png` shows the correct-destination
differential rig at 10,100,75/11,100,75 with the "Changed the block at 10, 100,
75" line and the teleport to 12.5,100,75.5; `bridge-blocked.png` the slice-18
control transcript at 10,100,65 and the teleport; `crank.png` the turned crank
with `ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd`;
`encased.png` the encased cross rig with the casing give; `gearbox-drop.png` the
placed vertical gearbox; `gearbox-turn.png` the turned parallel gearbox with
the pin above; `lateral.png` the six-way rig with `rpm=-32 class=rev`;
`shear-pin.png` the loot/removal phase. Verdict text:
`ports/_shared/evidence/createconnected/shots-51608954220/shots-verdict.txt`;
manifest with the same hashes beside it.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, dispatch run 51608954220 on test/github-actions-createconnected; the earlier red 51453960319 and intermediate e2e runs 51472205941 / 51605074607 also ran GitHub-hosted); single backend: no other backend tried

### Changelog

0.1.16: upstream `KineticBridgeBlock.tick` carried - a bridge destination half
facing elsewhere is a blocked front (whole-state comparison, never corrected in
place): the source is destroyed with `destroyBlock(pos, true)` (exactly one
`kinetic_bridge` drop) and the wrong-facing destination removes itself without a
second drop; a correct destination keeps both halves. Pure rules `BridgeFront`
and `bridge_front` replace the two-bool `bridge_front_action`, one new unit
test (61 total). Pin re-cut to Horizon ee172b7 + mixins 4b21053b, game 26.4.1,
launcher 0.2.123. Harness: verified y=99 floor fill with retry, ender dragon
killed and asserted gone at launch, slice-19 wrong-facing phase with the
correct-destination differential and frame.

## Slice 20 (evidence-only blocked re-verification; 0.1.16 delivered, no bump): brake/overstress, shear-pin cutting and clone-item face at ee172b7

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/none (no Rust change)

- **Gate (2026-12-24):** `licence-gate.py createconnected` exit 0
  (`AGPL-3.0-or-later status=ported-partial -> dispatchable`);
  `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update,
  never an Add`). Manifest already on the campaign pin (`0.1.16`, game 26.4.1,
  horizon `ee172b7…`, mixins `4b21053b…`) - no re-cut, no bump. Delivered
  package: 71,443 B sha256 `595853de9856f1b38792c7a5e3a0556b7b65fc6255e7743cdf9cae0d4dc8b9ab`;
  registry `main` head: 0.1.16 with the same sha256; no open GitHub PR or
  GitLab MR -> next unused version would be 0.1.17 (not used: no product
  change). Gate + grep log:
  `ports/_shared/evidence/createconnected-topup/gate-slice20-recheck-ee172b7.log`.
- **Parent surface re-check (`ports/create_reborn` 0.1.41, ee172b7, read-only):**
  `grep -rn 'brake' ports/create_reborn/{src,data}` = 0 hits (exit 1);
  `grep -rn 'register_recipe_type' …` = 0 hits (exit 1) with the saw reading
  the static `sawing_for` table (`src/runtime.rs:680`, `SAWING` in
  `src/runtime/sawing.rs`); `grep -rn
  'stress_impact\|StressImpact\|consumer\|overstress' …` = 2 hits, both
  comments (`src/lib.rs:1140`, `src/runtime.rs:491`: "Stress *impact* is not
  modelled (no landed consumer takes stress)"); `grep -rni
  'zinc\|brass_ingot\|iron_sheet' ports/create_reborn/data` = 0 hits.
- **Jar census re-derived** (`create_connected-1.3.4-mc1.21.1.jar` sha256
  `3b270005…6ffe`): `data/create_connected/recipe/crafting/kinetics/brake.json`
  (`create:andesite_casing` + `create:shaft` + `minecraft:redstone` +
  `minecraft:obsidian` -> `create_connected:brake`), `blockstates/brake.json`
  (`axis` x `powered`); `data/create/recipe/cutting/shaft.json`
  (`create:cutting`, `processing_time: 200`, `create:shaft` -> shear pin).
- **ee172b7 clone-item gap re-checked:** `CloneItemStackEvent`
  (`ports/_shared/sdk/ee172b7/crates/horizon-mod-vocab/generated/mod_api_generated.rs:19846-19852`)
  carries `dimension, pos, block, state, include_data` only; `surface.json` has
  0 stamped `block_clone_item` hooks. The bridge clone-item face stays
  `blocked(clone-face-not-in-hook)`.
- **Coverage re-check (fresh evidence, same symbols):**

  | Family | Status at `create_reborn` 0.1.41 / ee172b7 (2026-12-24) |
  |---|---|
  | brake | `blocked(parent-surface: create_reborn stress consumer/overstress model)` |
  | shear_pin overstress snap | `blocked(parent-surface: create_reborn stress model)` |
  | shear_pin recipe (cutting/shaft) | `blocked(parent-surface: create_reborn:mechanical_saw)` |
  | kinetic_bridge clone-item face | `blocked(clone-face-not-in-hook)` |
  | 19 landed slices (61 unit tests, 8 frames, run 51608954220) | `tested` — unchanged |

- **Verdict:** no bump, no hosted run, no publish: an inert brake or invented
  cutting machine is refused by the add-on rule, and the brief's alternative
  (crank handle side, upstream `facing`) was already carried in slices 5-6.
  0.1.16 stays delivered. Report: `var/migration/slice-createconnected-hy4.md`.

Visual: headless (no in-game leg ran this slice: pin-gated blocked re-verification with no product change and no e2e dispatch, so there was no frame to capture), no frames, no visual claim

CI: backend=none (no CI dispatch: pin-gated blocked re-verification with no product change and no in-game assertion to run; licence/dispatch/registry/main/package gates and parent/jar grep evidence only, no hosted ladder or e2e job was dispatched); single backend: no other backend tried

CF (slice 20, evidence-only): not-applicable (blocked re-verification with no product change, no version bump and no publish; the delivered 0.1.16 package sha256 595853de9856f1b38792c7a5e3a0556b7b65fc6255e7743cdf9cae0d4dc8b9ab is unchanged)

### Changelog

None: evidence-only. No package byte changed; 0.1.16 stays delivered and the
brake/overstress, shear-pin cutting recipe and clone-item face rows keep their
exact `blocked(...)` symbols.

## Next slice

Carry `createconnected:inverted_clutch` — the one remaining recipe family whose ingredients bind entirely to the parent's landed surface. Exact gap line: the coverage row `remaining kinetics (clutches beyond the parent's, ...)` → `blocked(parent-surface: create_reborn:<specific id>)`, narrowed to `createconnected:inverted_clutch` ↔ `create_reborn:clutch`: both conversion recipes (`data/create_connected/recipe/crafting/kinetics/inverted_clutch_from_conversion.json`, `clutch_from_conversion.json`) take/return `create_reborn:clutch` (block/item landed in `ports/create_reborn/data/create_reborn/horizon/block/clutch.json`, `item: true`), and the jar carries `assets/create_connected/blockstates/inverted_clutch.json` (`axis` x `powered`) plus its loot table. It fits `deep` as an agent port on the existing kinetic-pin glue: the inverted clutch's `powered` state is derived from redstone input and read as the inverse of the parent clutch's `powered=false` pass condition, so no absent parent stress or recipe-type surface is needed. In-game assertion: place `createconnected:inverted_clutch[axis=x]` between a `create_reborn:shaft[axis=x,speed=fwd]` and a `createconnected:shear_pin[axis=x]`, power it with a lever and read `ctl block` on the pin to assert `createconnected:shear_pin[axis=x,speed=fwd]`; flip the lever off and assert `ctl block` reads `createconnected:shear_pin[axis=x,speed=stop]` while the same differential on `create_reborn:clutch` passes `fwd` unpowered and stops powered; also craft both conversion recipes in a real 2x2 grid asserting result ids/counts and ingredient consumption.

## Slice 21 (0.1.17): the inverted clutch (redstone-powered coupling)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

- **Pin / gate (2026-12-25):** manifest already at ee172b7 + mixins 4b21053b, game 26.4.1, launcher 0.2.123 (re-cut in slice 19; no re-cut, no double-bump). `licence-gate.py createconnected` exit 0 (`AGPL-3.0-or-later status=ported-partial -> dispatchable`); `dispatch-gate.py createconnected` exit 0 (`OURS on main: publish an Update, never an Add`). Registry `main` head: 0.1.16 (sha256 `595853de9856f1b38792c7a5e3a0556b7b65fc6255e7743cdf9cae0d4dc8b9ab`), no open GitHub `submit/createconnected-*` PR and no open GitLab MR (project 89912220) -> next unused version **0.1.17**. Delivered package at the gate: 71,443 B sha256 `595853de…b9ab`; `verify-sdk-package.py` exit 0 (61 tests, clippy 0 warnings). Gate log: `ports/_shared/evidence/createconnected-topup/gate-slice21.log`. `repin-port.sh --check` failed with a SyntaxError (line 55 unmatched `)` in campaign tooling), read-only and not needed: the manifest is already on ee172b7 and `.horizon/sdk` is staged.
- **Jar census (re-derived):** `create_connected-1.3.4-mc1.21.1.jar` sha256 `3b270005…6ffe`: `assets/create_connected/blockstates/inverted_clutch.json` (`axis` x `powered`, 6 variants with the same axis rotations as this port's generated blockstates), `data/create_connected/recipe/crafting/kinetics/inverted_clutch_from_conversion.json` and `clutch_from_conversion.json` (both shapeless, swapping `create:clutch` and `create_connected:inverted_clutch`), `data/create_connected/loot_table/blocks/inverted_clutch.json`, lang `"Inverted Clutch"` and the ponder summary "Inverted Clutches will not relay rotation... unless they are powered by Redstone".
- **Upstream rule (clean-room read, public repo tag `1.3.4-mc1.21.1`, commit 741c951e):** `InvertedClutchBlock extends ClutchBlock`; `neighborChanged` compares `POWERED` with `worldIn.hasNeighborSignal(pos)`, cycles `POWERED` and detaches kinetics. The parent's `create_reborn:clutch` passes rotation while `powered=false` and breaks the line while `powered=true` (`ports/create_reborn/src/runtime.rs`); the inverted clutch is that condition reversed.
- **Rule (runtime.rs, 5 new tests, 66 total):** `INVERTED_CLUTCH`, `PARENT_CLUTCH`, `clutch_couples(inverted, powered)` (`inverted == powered`), `powered_from_signal(signal)`, `is_inline_clutch(id)`, and a new `Met::InlineClutch { axis, speed, couples }` arm in `walk`: a coupled clutch continues the path straight along its axis, and a coupled parent clutch with no far neighbour still serves as a kinetic landing from its own `speed` (regression for slice 2's `(0,100,25)` rig); our inverted clutch declares no `speed`, so it never masks the other end. `shaft_towards` covers `INVERTED_CLUTCH` on its own axis.
- **Glue (lib.rs):** the new `InvertedClutchPart` (`#[mod_api::horizon_part]` on `BlockPart::neighbor_changed_v2`) reads `level.has_neighbor_signal(pos)` and writes `powered` through `LevelWriteHost::set_block_property` with `CLUTCH_UPDATE_FLAGS = 3` (NEIGHBORS | CLIENTS bits), attached to `createconnected:inverted_clutch` in `register`. `met_from_state` classifies both inline clutches; `block_changed` marks their dimension dirty (which re-solves tracked pins).
- **Content:** `inverted_clutch` block (`iron_block` template, `axis` enum + `powered` boolean, `item: true`), loot table, pickaxe tag, creative tab, both conversion recipes from `create_reborn:clutch` and back; textures, two models, 6 blockstate variants, item model and lang regenerated by `tools/gen_assets.py` (`--check` clean, 52 generated files; 13 generated PNGs, 0 identical to the jar's 75 texture entries).
- **Harness (tools/e2e.sh + craft_check.py):** slice-21 phase at (8,100,38)/(9,100,38)/(10,100,38) with a lever above at (9,101,38), the parent-clutch differential at z=40, loot break at (6,100,38), frame `inverted-clutch.png` in the same default leg; `craft_check.py` crafts both conversion recipes in the 2x2 grid, asserting result ids/counts and ingredient consumption. Global `SELFTEST=1` still inverts at slice 7's waterlogged phase (as in prior slices); this phase's fail-capability is the lever-on/off before/after differential, the exact `/ccp` readout and the opposite parent-clutch differential.

### Upstream defects fixed

1. **Recipe ingredient shape (1.21.1 vs 26.4.1):** the jar's two conversion recipes write `"ingredients": [{ "item": "..." }]`, the pre-1.21.2 object form. Horizon 26.4.1 expects the bare id string (as every other recipe in this port already uses). Carried over verbatim, the recipes were skipped at data load (measured on hosted run 51690901935: `create_reborn:clutch -> inverted_clutch (conversion) -> null (grid {"100": "create_reborn:clutch"})`). The port ships `"ingredients": [ "create_reborn:clutch" ]` and `[ "createconnected:inverted_clutch" ]`, so both conversions craft in game.
2. **Loot table shape (1.21.1 vs 26.4.1):** the jar's `inverted_clutch` loot table writes `"conditions": [...]` plus `bonus_rolls` and `random_sequence`. Horizon 26.4.1's block loot tables use one `"condition": {"type": "minecraft:survives_explosion"}` (as all other loot tables in this port). Carried verbatim, a survival pickaxe break yielded `drops: {}` (hosted run 51686795349). The port ships the 26.4.1 single-condition shape, and the break now drops exactly 1.

### Red first (hosted, GitHub Actions)

- fmt-only red **51681375116** @ `c542950` (one `assert!` rustfmt diff in the new test, applied verbatim) and compile red **51682366191** @ `8578607` (fmt red on a trailing blank line in the red stub; applied) and **51684125309** @ `b8e7025` (`E0107` `NeighborChangedV2Event<'_>` has 0 lifetime params; `E0658` `const fn is_inline_clutch` cannot call non-const `PartialEq` on `&str`); both fixed in the branch.
- Unit red **51686298427** @ `53f8b5f`: fmt `EXIT:0`; unit `EXIT:101` - `test result: FAILED. 61 passed; 5 failed`, exactly the five new tests (`an_inverted_clutch_couples_only_while_powered`, `a_powered_inverted_clutch_passes_a_driving_shaft`, `the_parent_clutch_keeps_its_unpowered_pass_condition`, `a_coupled_parent_clutch_with_no_far_neighbour_keeps_its_own_speed`, `an_inverted_clutch_has_a_shaft_towards_its_own_axis`); e2e skipped by `needs: ladder`.
- Intermediate e2e reds kept honestly (ladder green each time): **51686795349** @ `dc3d8b0` (loot table 1.21.1 shape -> `drops: {}`), **51690901935** @ `c67572d` (conversion recipe 1.21.1 ingredient object -> no result).

### Green (hosted, GitHub Actions)

- run **51693081424** @ `70d83b4` (`https://github.com/AdLf0208/createconnected/actions/runs/51693081424`, branch `test/github-actions-createconnected`, `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`): fmt `EXIT:0`; unit `test result: ok. 66 passed; 0 failed` `EXIT:0`; clippy `EXIT:0` (**0 warnings**); package built twice `BUILD_CMP=identical` (**77,566 B**, sha256 `3014befebea9c6c244d394f36535d2ea22389e98848d395d89565a1f949e3f75`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`SDK_PIN=ee172b7…`); e2e default `PASS` + `EXIT:0`; inverted `SELFTEST=1` leg `FAIL` + `EXIT:1` naming the observed `createconnected:crank_wheel[axis=y,facing=up,speed=stop,waterlogged=true]` against the inverted `waterlogged=false`; `SHOT_GATE=PASS frames=9`.
- **In game (same default leg, slice-21 phase):** `createconnected:inverted_clutch[axis=x,powered=false]` behind a fwd shaft leaves the pin `speed=stop`; the powered lever drives `powered=true` and the pin reads `createconnected:shear_pin[axis=x,speed=fwd]`, with `/ccp speed 10 100 38` replying exactly `ccp_speed createconnected:shear_pin at 10 100 38 rpm=32 class=fwd`; flipping the lever off returns `powered=false` and drains the pin to `stop`; the parent-clutch differential passes `fwd` unpowered and stops powered; both conversion recipes craft in the 2x2 grid (`create_reborn:clutch -> createconnected:inverted_clutch -> create_reborn:clutch`) with result ids/counts and ingredient consumption asserted; survival pickaxe break drops exactly 1 `inverted_clutch`.
- **Delivered:** `createconnected.hmod` 77,566 B sha256 `3014befebea9c6c244d394f36535d2ea22389e98848d395d89565a1f949e3f75`, deployed by `gh-slice.sh mirror` from `hmod-package-51693081424`.

Visual: Visual: screenshots read-open 9 frame(s), sha256 04ad97847456e6755dd20f636f714c6d49a16f03d9a618ee3b4085776b6b022a, b5bd4912d970f8896749c5dfed3987c23f837e7a95bd63d45ec069d0c48749c3, d0b2e8488588acdc0e6390046111b5998a9ffd0d2d574ad86a03ce36c5f622dd, 93c8a9bcd470009558e59bc456d01144957f38621a155f3cb3be343733e2127d, 2a5736501445a658d7f746e5373755ea9f0ead4334153e074e36f0f6f33bd7f1, 3adf6a9bcd43d5b8eaf2c63f59b61cdce340b7c2c4470683863f436947dd0c21, 0d8a003fe2b1e7005617073f31bf970dd39ea2c68e542a8add646d635da3c626, 1b544be8cad923506b3920e12f25e31f258605cb929644ce0eb916a804d9e2d6, d4f1313d4533993be7a0a928cf406d66428ec8f6e498309fa4df2aa451e76775, verdict recorded, PNGs deleted

The nine frames (`bridge-blocked`, `bridge-wrong-facing`, `crank`, `encased`, `gearbox-drop`, `gearbox-turn`, `inverted-clutch`, `lateral`, `shear-pin`) were each read-open against the parsed assertions of the same default leg; all agree and none contradicts. `inverted-clutch.png` shows the slice-21 setblock lines at 8/9/10,100,38 and 9,101,38 with the chat transcript `ccp_speed createconnected:shear_pin at 10 100 38 rpm=32 class=fwd`; `crank.png` shows the turned crank with `ccp_speed ... at 1 100 50 rpm=32 class=fwd`; `encased.png` the encased cross rig with the casing give; `gearbox-drop.png` the placed vertical gearbox; `gearbox-turn.png` the turned parallel gearbox with the pin above; `lateral.png` the six-way rig with `rpm=-32 class=rev`; `bridge-wrong-facing.png` the correct-destination differential; `bridge-blocked.png` the blocked front; `shear-pin.png` the survival loot phase. Verdict text: `ports/_shared/evidence/createconnected/shots-51693081424/shots-verdict.txt`; manifest with the same hashes beside it.

CI: CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, push-triggered green run 51693081424 on test/github-actions-createconnected; the red ladder runs 51681375116 / 51682366191 / 51684125309 / 51686298427 and intermediate e2e runs 51686795349 / 51690901935 also ran GitHub-hosted); single backend: no other backend tried

CF: pending publication

### Changelog

0.1.17: the inverted clutch is carried with its redstone-driven `powered` state and both shapeless conversion recipes against `create_reborn:clutch`. It relays rotation along its axis only while powered, the inverse of the parent clutch's `powered=false` pass condition (`InvertedClutchPart::neighbor_changed_v2`, `Met::InlineClutch`, `clutch_couples`), proved in game with a lever on/off differential, an exact `/ccp` readout, the opposite parent-clutch differential, both 2x2 conversion crafts and its survival loot. The jar's 1.21.1 recipe-ingredient object and 1.21.1 loot-table condition shape were corrected to 26.4.1 forms. 66 unit tests (5 new).

## Next slice

Re-check the remaining blocked rows at the next `create_reborn` pin: `blocked(parent-surface: create_reborn stress consumer/overstress model)` (brake and shear-pin overstress snap), `blocked(parent-surface: create_reborn:mechanical_saw)` (shear-pin cutting recipe — parent saw still reads its compiled `sawing_for` table with 0 `register_recipe_type`), `blocked(clone-face-not-in-hook)` (encased cross clone item) and the remaining `createconnected` clutch variants (`centrifugal_clutch`, `freewheel_clutch`, `overstress_clutch`) which bind to absent parent stress/RPM-threshold surfaces. The next workable family is the freewheel clutch's direction threshold if the parent ever exposes signed RPM to an addon; until then an honest pin re-check with exact grep evidence is the deliverable. In-game assertion when unblocked: place `createconnected:freewheel_clutch[axis=x]` between a `create_reborn:shaft[axis=x,speed=rev]` and a `createconnected:shear_pin[axis=x]`, configure the accepted direction and assert `ctl block` on the pin reads `stop` for the wrong direction and `rev` for the configured one.
