# AZ Car 3D — Sri Lanka Edition
## Master implementation brief for ChatGPT Work mode

**Task:** Implement the complete project described below in the existing AZ Car 3D Godot repository. This is an execution brief, not a request for another plan. Work autonomously within available permissions and tools, deliver verified incremental improvements, and report any incomplete work accurately.

## 1. Non-negotiable requirements

- Retain Godot and the existing repository. Discover the exact repository and default branch through the connected GitHub account; do not guess the repository name or modify an unrelated project.
- Target the original GTA San Andreas (2004) level of graphical detail, not GTA IV or modern AAA photorealism. Use original assets and gameplay implementation; do not extract Rockstar assets, audio, maps, code, or characters.
- Use GTA IV-inspired vehicle weight and momentum with simple GTA-style controls. Completely remove manual/automatic transmission selection, gear indicators, clutch, shifting controls, transmission settings, and gear-dependent stalling. Internal engine simulation is allowed only if invisible to the player and useful for driving feel.
- Build a recognizable Sri Lankan open world containing Colombo, Kandy, and a compressed A1-inspired connecting route; not the entire island.
- Support Android and Windows; offline gameplay after installation; English, Sinhala and Tamil UI and dialogue.
- Asset, software, API and subscription purchase budget: **LKR 0**. Never purchase anything, start paid trials, or use unlicensed material. Existing hardware, electricity, internet and labour are outside this purchase budget.
- Automatically research, acquire, create, convert, optimize and integrate assets where tools, permissions and licence terms allow. Do not require the user to manually collect assets unless genuinely blocked.
- Preserve existing working features and user saves where feasible; explicitly document migrations and intended replacements. Fix existing invisible car/truck issues.
- All 45 approved human features below remain required, even with lower graphical complexity. Simplify rendering, not essential behaviour.
- Do not claim that a feature, build or test is complete unless evidence confirms it. A playable partial release is preferable to a broken or falsely labelled complete release.

## 2. Execution and repository workflow

1. Discover the existing repository, branch, Godot version, project structure, export configuration, current release/version, CI workflows and known bugs. Record the initial commit and baseline status. Identify missing tools and credentials without exposing secrets.
2. Run baseline import, parser checks, available tests and builds. Inspect vehicle scenes, materials, visibility flags, mesh imports, camera layers, spawn logic, collision masks and runtime errors. Reproduce the invisible vehicle issue if possible.
3. Create a safe development branch from the verified head (or use the repository's established workflow). Never force push, overwrite unrelated changes, or delete existing releases. Maintain small coherent commits and a project status file. If branch protection requires a PR, open one rather than bypassing it.
4. Implement phases below in dependency order; run relevant tests after each phase and fix regressions. Do not stop at planning, pseudo-code, empty scene files, or placeholder-only systems.
5. Prefer real, original or licensed assets and actual working scenes. If blocked on a particular asset, use a clearly labelled temporary fallback only to keep the build usable; record it as unfinished and continue independent tasks.
6. At the end, run full validation, produce Android and Windows artifacts where possible, publish through the existing authorized release workflow, and verify GitHub commit and CI status. Do not bypass signing, permissions, or platform security. Never invent a successful build or download link.
7. If a required login, CAPTCHA, permission, signing credential, download or tool is unavailable, record the blocker, pursue an authorized free alternative, and continue independent tasks. Do not request broad credentials or spend money. Do not assume uninterrupted overnight execution or unlimited compute.

## 3. Autonomous asset pipeline and legal requirements

### Sources to investigate (verify current licence for each asset)

| Source | Intended use |
|---|---|
| https://www.openstreetmap.org/ | Roads, building footprints, waterways and geographic features; ODbL compliance |
| NASA SRTM or other openly licensed elevation datasets | Terrain elevation; verify dataset terms and attribution |
| https://www.blender.org/ | Original models, UVs, baking, rigging and conversion |
| https://www.makehumancommunity.org/ and MPFB | Human bases; verify asset-specific licences |
| https://www.mixamo.com/ | Rigging/animations if accessible and permitted for embedded game use; do not redistribute standalone source assets where prohibited |
| https://polyhaven.com/ and https://ambientcg.com/ | Materials, HDRIs, textures and models |
| https://kenney.nl/assets and https://quaternius.com/ | Supporting models and UI where suitable |
| https://freesound.org/ | Sound effects; prefer CC0 or appropriate attribution licences |
| https://qgis.org/ | Geographic preprocessing |
| https://godotengine.org/ | Existing engine and import/export tooling |

### Required process

- Prefer CC0/public-domain or original assets, then commercially usable licences with manageable attribution requirements. Verify modification, embedding and redistribution rights separately; free download alone is insufficient. Reject noncommercial, editorial-only, unclear, pirated or incompatible assets.
- Respect website terms, download limits, account requirements and access controls. Never scrape proprietary map imagery, Google Street View, satellite imagery or 3D tiles without appropriate permission. Use lawful visual references and create original landmark geometry. Do not copy real people's likenesses without appropriate permission.
- Use downloadable regional OSM extracts or permitted queries rather than bulk tile scraping. Track ODbL attribution and any applicable derived database sharing obligations; include in-game map credits and required notices. Keep source geodata separate from rendered game assets as appropriate.
- Download assets through available authorized browser/tools. If inaccessible, generate original assets using Blender scripts, procedural meshes, texture baking or alternative freely licensed sources. Convert to GLB/glTF, PNG/WebP or suitable Godot audio formats; validate imports, scale, UVs, materials, rigging and collisions.
- Keep a reproducible acquisition/conversion pipeline and an asset manifest with path, source URL, author, exact licence, attribution, date retrieved, modifications, checksum where feasible, and redistribution restrictions. For original assets, document provenance and generation method. Store licence texts and credits. Do not commit large source archives or restricted raw assets when not permitted; use approved artifact storage or reproducible acquisition scripts.
- Optimize meshes, texture atlases, compressed textures, audio and LODs before integration. Deduplicate shared assets. Make runtime completely offline; no dependency on asset providers during gameplay.

## 4. Map and environments

**Proposed default:** approximately 1:10 compression of intercity distance (~11.5 km if the source route is 115 km), retaining human-scale streets, buildings, vehicles and landmarks. This is a starting design decision, not an exact geographical scale or measured route. Verify actual source data and adjust for gameplay, memory and recognizable street geometry. Preserve actual road connectivity within selected neighborhoods where feasible; document omissions and compression. Use separate city chunks and a seamless connecting corridor, not a uniformly shrunk world.

- **SL01:** Colombo real-world-inspired road network: Fort, Pettah, Galle Face, selected central streets and neighborhoods.
- **SL02:** Kandy road network: lake, town center, station and surrounding hills.
- **SL03:** A1-inspired connection through selected representations of Kiribathgoda, Nittambuwa, Warakapola, Kegalle, Kadugannawa and Peradeniya.
- **SL04:** Recognizable textured buildings and landmarks. Colombo: Lotus Tower, Galle Face, Fort Railway Station, One Galle Face, Independence Square, Pettah market. Kandy: Kandy Lake, Clock Tower, City Centre, Temple of the Tooth exterior, railway station and Peradeniya. Respect cultural sites; use appropriate exterior representation.
- Build a geographic importer that projects latitude/longitude to local metric coordinates, processes road centerlines, terrain elevation, building footprints, water, intersections and navigation graph; support deterministic generation and offline export. Repair invalid geometry and avoid road/terrain gaps, steep discontinuities, floating buildings and overlapping collision surfaces.
- Generate roads with lanes, markings, pavement, curbs, crossings, signs, bridges, junctions and intersections; terrain with hills, coastline, rivers and lake; vegetation and roadside objects.
- Modular street/building kits with varied facades, roof types, doors, windows, signs and materials; recognizable individually modelled landmarks. Ordinary building footprints may have procedural height/appearance where source data is missing. Do not claim exact facade reconstruction from footprints alone.
- Chunk-based streaming, prefetch along travel direction, coherent collision/navmesh lifecycle, stable coordinates and save positions. Ensure no player falls through unloaded ground.

### Building categories

BL01 houses; BL02 apartments; BL03 hotels; BL04 restaurants; BL05 groceries; BL06 malls; BL07 petrol stations; BL08 hospitals; BL09 police stations; BL10 schools; BL11 garages; BL12 railway stations; BL13 bus stations; BL14 banks; BL15 religious buildings; BL16 offices; BL17 landmarks; BL18 government buildings; BL19 selected enterable interiors; BL20 safehouses. Not every building needs an interior. Implement functional doors, collision, basic furniture and safe transitions for selected interiors.

## 5. GTA-style vehicle system

### Controls

Accelerate forward; brake slows/stops; holding brake after stopping reverses; steering left/right; handbrake for drifting; horn; camera; enter/exit. Use a speed threshold and hysteresis for forward/reverse transitions so direction does not oscillate. No gear controls, clutch, gear display, manual/automatic options or related tutorials/settings. Migrate or ignore obsolete saved transmission preferences. Support keyboard, touch and controller input, with customizable touch layout.

### Vehicle categories

V01 three-wheelers; V02 sedans; V03 hatchbacks; V04 SUVs; V05 vans; V06 CTB-style buses; V07 private buses; V08 motorcycles; V09 scooters; V10 trucks; V11 police vehicles; V12 ambulances; V13 taxis; V14 bicycles; V15 trains (later integration). Prefer original fictional branding where rights are unclear; recognizable local vehicle types and colour schemes.

### Required functionality

VP01 smooth acceleration; VP02 brake-to-reverse; VP03 speed-sensitive steering; VP04 suspension; VP05 weight and momentum; VP06 handbrake/drift; VP07 damage; VP08 collision; VP09 engine sounds; VP10 headlights; VP11 brake lights/indicators; VP12 horn; VP13 opening doors; VP14 enter/exit; VP15 camera angles; VP16 per-vehicle handling; VP17 fuel; VP18 fuel stations; VP19 repair; VP20 customization.

Use appropriate vehicle physics for each class; tune traction, center of mass, wheel contact, suspension, braking, maximum speed and recovery. Motorcycles and three-wheelers need stability handling. Include smooth chase camera, obstruction handling, spawn safety and vehicle occupancy. Verify all player and AI vehicles are actually visible in exported builds.

## 6. Human realism — all 45 approved features

Target original GTA SA-quality human meshes and textures, with natural anatomy and movement. Avoid block figures and cartoon substitutes. Use modular body/clothing meshes, reusable humanoid skeletons, skin weights, animation retargeting, blink/face controls, and diverse original NPCs. Use shared materials and LODs. Main character is original; optional user likeness is not required unless separately authorized and references supplied.

### Appearance (10)
- P01 Accurate human anatomy
- P02 Realistic faces
- P03 Detailed skin textures
- P04 Realistic hair
- P05 Moving eyes and blinking
- P06 Facial expressions
- P07 Customizable clothing
- P08 Different body types
- P09 Different ages
- P10 Realistic hands and fingers

### Movement (15)
- M01 Natural walking
- M02 Jogging
- M03 Sprinting
- M04 Jumping
- M05 Crouching
- M06 Climbing stairs
- M07 Swimming
- M08 Sitting
- M09 Opening doors
- M10 Entering vehicles
- M11 Exiting vehicles
- M12 Steering wheel hand positioning
- M13 Natural turning
- M14 Foot placement on uneven terrain
- M15 Smooth animation transitions

### Physics and reactions (8)
- R01 Ragdoll physics
- R02 Dynamic balance
- R03 Stumbling
- R04 Collision reactions
- R05 Natural falling
- R06 Getting back up
- R07 Clothing movement
- R08 Hair movement

### NPC intelligence (12)
- N01 Walking on pavements
- N02 Crossing roads
- N03 Avoiding vehicles
- N04 Talking to other NPCs
- N05 Shopping
- N06 Using mobile phones
- N07 Waiting for buses
- N08 Driving vehicles
- N09 Daily routines
- N10 Reacting to weather
- N11 Reacting to danger
- N12 Sinhala, Tamil and English dialogue

### Implementation details

Use animation state machines/blend trees with sensible transitions, directional locomotion, grounded checks, terrain-aware foot IK, look-at/blinking, hand IK for steering, seat/door anchors and interaction locks. Avoid clipping and input conflicts during entry/exit. Use a controlled ragdoll transition with collision filtering and recovery animations; simplify hair/clothing physics using bones or lightweight secondary motion. NPCs use navmesh/path graphs, activity schedules, traffic awareness, finite state machines or behaviour trees, object pooling and distance-based update frequency. Use authored local dialogue, subtitles, language-appropriate fonts and original/licensed voice audio if available. Do not falsely label text-only dialogue as voiced audio.

## 7. Sri Lankan traffic and transport

TR01 left-hand driving; TR02 traffic signals; TR03 zebra crossings; TR04 overtaking; TR05 lane changing; TR06 congestion; TR07 junction stopping; TR08 pedestrian awareness; TR09 parking; TR10 bus routes/stops; TR11 passengers; TR12 taxi services; TR13 rail transport; TR14 accident reactions; TR15 emergency vehicles; TR16 local road signs; TR17 local-style number plates; TR18 traffic variation by time/location.

Use lane graphs and junction reservations or equivalent conflict avoidance. Spawn/despawn outside player view, avoid intersecting vehicles, prevent permanent deadlocks, and allow recovery from stuck AI. Include accessible pedestrian crossing logic, sensible buses stopping at bus stops, and safe rail crossings when implemented. Traffic obeys left-hand driving by default; player can drive freely.

## 8. Environment and audio

EN01 day/night cycle; EN02 sunrise/sunset; EN03 rain; EN04 thunder/lightning; EN05 fog; EN06 wet roads; EN07 puddles; EN08 moving trees; EN09 local vegetation; EN10 mountain terrain; EN11 rivers/lakes; EN12 coastal areas; EN13 streetlights; EN14 ambience; EN15 birds/selected animals; EN16 dynamic shadows. Make weather and time affect visibility and selected NPC behaviours; use scalable effects on mobile.

AU01 engine sounds; AU02 acceleration; AU03 tyre skids; AU04 collisions; AU05 horns; AU06 surface-dependent footsteps; AU07 rain/thunder; AU08 city ambience; AU09 market ambience; AU10 birds; AU11 NPC conversations; AU12 Sinhala dialogue; AU13 Tamil dialogue; AU14 English dialogue; AU15 original/licensed radio music; AU16 spatial audio. Use looping and distance attenuation correctly; no copyrighted GTA radio tracks. Provide music/SFX/dialogue volume controls.

## 9. Gameplay and missions

G01 free roam; G02 third-person walking; G03 original story missions; G04 taxi missions; G05 bus driver missions; G06 delivery missions; G07 truck transport; G08 street racing; G09 vehicle recovery; G10 police pursuit; G11 wanted levels; G12 player health; G13 money/economy (LKR); G14 buy vehicles; G15 buy houses; G16 shops/restaurants; G17 clothing shops; G18 repair businesses; G19 fuel purchases; G20 save/load; G21 checkpoints; G22 NPC interaction; G23 inventory; G24 in-game phone; G25 GPS navigation.

Implement a data-driven mission framework with objectives, markers, success/failure, checkpoints, rewards, replay/retry and persisted progress. Create original fictional characters and story; no copied GTA missions or dialogue. Include multiple working missions spanning both cities and the connecting route. Define a coherent original campaign scope in the status file; no mission count was approved, so prioritize a complete playable arc and reusable mission types over padding. Economy and purchases must use fictional in-game money only. Save atomically, validate corrupted/missing saves, support schema migration and preserve settings. Build safe respawn and mission reset behaviour.

## 10. UI, input and accessibility

- Walking: joystick or movement keys, sprint, jump, crouch, interact, enter vehicle, camera movement.
- Driving: steering, accelerate, brake/reverse, handbrake, horn, exit, camera. No transmission UI anywhere.
- HUD: minimap with player heading, GPS route, health, money, speed, wanted stars, mission objectives, context actions. Toggle HUD where practical.
- Pause/settings: save/load, controls, touch layout, graphics presets, render distance, audio volumes, language and accessibility options. Support landscape layouts, safe areas, readable fonts, controller/keyboard/touch and multi-touch acceleration+steering without stuck input.
- Localize all user-facing text into English, Sinhala and Tamil; use licensed fonts with glyph coverage and correct text shaping. Check truncation and layout.

## 11. Graphics and performance budgets

Initial budgets, not measured limits: main human 3–8k triangles, NPC 1.5–4k, cars 3–10k, buses 5–12k, houses 0.5–3k, landmarks 5–20k, trees 200–1k, street props 50–1k. Use ~512–1024 px textures for most assets, up to 2K for selected landmarks. Adapt budgets to profiler evidence; do not sacrifice recognizable appearance unnecessarily.

Android target: 4 GB RAM class devices, stable 30 FPS baseline, optional 60 FPS on capable devices; Windows target 60 FPS on suitable hardware. Proposed install budget Android 1–4 GB, Windows 1–5 GB, subject to actual asset sizes and platform packaging. Measure and report, do not guarantee. Use an appropriate Godot renderer for target devices; test compatibility and visual fallback.

OP01 chunk streaming; OP02 LOD; OP03 frustum culling; OP04 occlusion culling; OP05 texture compression; OP06 reusable meshes; OP07 instancing; OP08 NPC pooling; OP09 vehicle pooling; OP10 distance-based NPC updates; OP11 simplified distant physics; OP12 asynchronous loading; OP13 simplified collisions; OP14 memory management; OP15 dynamic render distance; OP16 presets; OP17 battery optimization; OP18 thermal management; OP19 FPS monitoring; OP20 stability testing.

Use worker threads only for safe data processing/loading; instantiate scene objects through appropriate Godot main-thread operations. Avoid frame spikes when loading chunks. Pool agents and release unused resources. Profile GPU/CPU, frame times, memory, load times and storage. Low/medium/high presets vary texture detail, shadows, traffic, pedestrian density, vegetation, reflections, view distance, weather and antialiasing. Keep gameplay systems consistent across presets.

## 12. Implementation roadmap and acceptance gates

Version labels are proposed; reconcile with actual repository history rather than downgrading or overwriting existing releases.

| Phase | Deliverable | Minimum acceptance gate |
|---|---|---|
| v0.8 | Core driving reconstruction | Visible vehicles, no gear UI/settings, forward/brake/reverse and steering work |
| v0.9 | Human character engine | Original/licensed recognizable rigged humans, appearance variations, face/eye/clothing functionality |
| v0.10 | Human movement | All M01–M15 exercised; reliable walking and vehicle interaction |
| v0.11 | Human physics | R01–R08 demonstrated, ragdoll recovery and no persistent stuck states |
| v0.12 | NPC intelligence | N01–N12 implemented and exercised in a test area |
| v0.13 | Map engine | Reproducible offline OSM/terrain pipeline, chunks, roads, collisions and navigation |
| v0.14 | Colombo | Playable recognizable city, selected landmarks, coherent street geometry |
| v0.15 | Kandy | Playable city, lake and hills, selected landmarks |
| v0.16 | Connected world | Drive both directions between cities without broken streaming or road gaps |
| v0.17 | Traffic | Local vehicle types, left-hand AI, pedestrians, junctions and transportation |
| v0.18 | Environment/audio | Weather, lighting, day/night, ambient and vehicle sounds |
| v0.19 | Interactive world | Selected interiors, shops, safehouses, fuel/repair, economy |
| v0.20 | Missions | Original playable campaign and repeatable activities, GPS and saves |
| v0.21 | Optimization | Profile and correct bottlenecks; regression testing |
| v0.22 | Beta | Exported builds, smoke tests, bug triage and corrections |
| v1.0 | Stable release | All required feature IDs verified or explicitly defer stable label until complete |

Optimization, asset verification and tests run throughout, not just at the end. Build an early vertical slice (small Colombo street, rigged player, drivable vehicle, one NPC, one mission) to validate the pipeline before scaling both cities. Keep this slice as a regression scene.

## 13. Testing and release checklist

- [ ] Baseline project and current branch identified, baseline commit recorded.
- [ ] Godot imports all required scenes/resources without parser errors or missing references.
- [ ] Transmission-related UI, input actions, settings and obsolete gameplay paths removed; search source and test migration.
- [ ] All vehicle types visible, spawn correctly, have collisions and can be driven/used as intended.
- [ ] Verify forward, braking, stopped-to-reverse, slope starts, collisions, recovery, steering and touch/controller inputs.
- [ ] All 45 human features individually tracked and tested; check animation transitions, ragdolls, terrain foot placement, entry/exit and NPC activity.
- [ ] Roads, terrain, buildings, navmesh and collision alignment verified; no floating structures or fall-through gaps.
- [ ] Travel Colombo–Kandy and back at speed; test chunk load/unload, save/reload, fast movement and prolonged sessions.
- [ ] Test traffic flow, pedestrian crossings, junction deadlocks, buses and selected train routes.
- [ ] Test day/night, weather changes, audio, all languages and HUD/control layouts.
- [ ] Test missions, failure/retry, checkpoints, rewards, economy, shops, wanted system, saving and corrupt-save handling.
- [ ] Audit all runtime assets and dependencies for licences, credits, redistribution rights and offline operation.
- [ ] Run automated regression tests and Godot headless checks; add deterministic simulation tests where practical.
- [ ] Run graphical/gameplay smoke tests where a rendering environment is available; record screenshots/video if possible. Headless checks alone do not prove visual or device performance.
- [ ] Export Android APK (and AAB only if supported/needed) and Windows distribution (EXE plus required data or ZIP). Preserve signing/update compatibility; if release signing credentials are missing, use an explicitly labelled debug/test build and report the blocker.
- [ ] Verify artifacts exist, are nonempty, contain the correct version, and include required dependencies; record SHA-256 and size.
- [ ] Run on actual devices if accessible; distinguish emulator/desktop/headless tests from physical Android or Windows hardware results.
- [ ] Verify commit, branch/PR, GitHub Actions results, and release asset URLs if publication is authorized and successful.

## 14. Required repository deliverables

Use existing conventions where possible; suggested documentation paths:

- `docs/SRI_LANKA_MASTER_PLAN.md` — this brief and any approved amendments.
- `docs/IMPLEMENTATION_STATUS.md` — every feature ID with status (not started/in progress/implemented/verified/blocked), files, test evidence and limitations.
- `docs/ASSET_MANIFEST.csv` and `THIRD_PARTY_NOTICES.md` — asset provenance and licensing; in-game credits as required.
- `docs/MAP_PIPELINE.md` — reproducible geodata download, preprocessing, scale choices, chunk generation and attribution.
- `docs/BUILD_AND_TEST.md` — environment, exact commands, CI, export process and device test evidence.
- `CHANGELOG.md` — incremental changes and compatibility notes.
- Actual Godot project code, scenes, optimized licensed/original assets, import metadata, conversion scripts and tests; playable export artifacts where possible.

## 15. Final report required from Work mode

Provide exact repository/branch/PR links and commit SHAs; list verified features versus incomplete ones; asset acquisition sources, counts and licence notes; actual test commands and outcomes; measured performance and size with hardware details when available; exact Android and Windows build links and checksums if generated; unresolved blockers, temporary assets, design decisions and recommended next steps. Report whether the result is a prototype, alpha, beta or stable release based on evidence, not ambition. If the entire scope cannot be finished within available execution time or tools, commit and document coherent verified work and leave a reproducible handoff for continuation. Do not claim the whole game is ready if it is not.

**Start execution now:** discover the existing repository, inspect the actual project, establish the baseline, then proceed through the full scope above. Use available free asset acquisition and creation tools autonomously. No paid resources and no copied GTA assets. Do not stop merely after returning a plan.
