# Sri Lanka Edition implementation status

Stage **prototype**. This branch implements an optional eight-stop courier slice, a playable on-foot courier and two driving fixes in the shared game. The existing Meridian career and saves remain accessible. The original authored map scope is documented in [MAP_PIPELINE.md](MAP_PIPELINE.md).

The baseline is `ebb4cd5d4d59bbabb6c5a3e7d8cf900828552626` on `claude/3d-car-game-android-mroklb`. Tests ran headlessly under Godot 4.4.1. “Verified” below is limited to the stated behavior and test scope. It does not establish rendered or physical-device behavior.

| ID | Status | Evidence or remaining scope |
| --- | --- | --- |
| SL01 | In progress | Colombo is a small original roadside cluster |
| SL02 | In progress | Kandy is a small original roadside cluster with a decorative lake |
| SL03 | In progress | About 1.42 km of original corridor; headless truck simulation reached all 14 targets on the outbound and return legs |
| SL04 | In progress | Original Lotus Tower and lake approximations; other landmarks pending |
| BL01 | Not started | — |
| BL02 | Not started | — |
| BL03 | Not started | — |
| BL04 | Not started | — |
| BL05 | Not started | — |
| BL06 | Not started | — |
| BL07 | Not started | — |
| BL08 | Not started | — |
| BL09 | Not started | — |
| BL10 | Not started | — |
| BL11 | Not started | — |
| BL12 | Not started | — |
| BL13 | Not started | — |
| BL14 | Not started | — |
| BL15 | Not started | — |
| BL16 | Not started | — |
| BL17 | Not started | — |
| BL18 | Not started | — |
| BL19 | Not started | — |
| BL20 | Not started | — |
| V01 | Not started | — |
| V02 | Not started | — |
| V03 | Not started | — |
| V04 | Not started | — |
| V05 | Not started | — |
| V06 | Not started | — |
| V07 | Not started | — |
| V08 | Not started | — |
| V09 | Not started | — |
| V10 | Verified | models.gd — prototype courier truck, mesh hierarchy, collider and movement checks |
| V11 | Not started | — |
| V12 | Not started | — |
| V13 | Not started | — |
| V14 | Not started | — |
| V15 | Not started | — |
| VP01 | Verified | vehicle.gd — road acceleration check |
| VP02 | Verified | vehicle.gd — braking and held-brake reverse checks |
| VP03 | Verified | vehicle.gd — steering regression check |
| VP04 | Not started | — |
| VP05 | In progress | Shared arcade momentum; no measured weight transfer |
| VP06 | In progress | Existing handbrake input; detailed drift tuning pending |
| VP07 | Not started | — |
| VP08 | Verified | vehicle.gd — boundary and floor contact checks |
| VP09 | In progress | Existing synthesized engine audio |
| VP10 | In progress | Original car headlight meshes; switching and beams pending |
| VP11 | In progress | Static tail light meshes; signals and brake lighting pending |
| VP12 | Not started | — |
| VP13 | Not started | — |
| VP14 | Not started | — |
| VP15 | In progress | Existing three camera angles; physical-device verification pending |
| VP16 | In progress | Existing vehicle parameters plus truck-specific values |
| VP17 | Not started | — |
| VP18 | Not started | — |
| VP19 | Not started | — |
| VP20 | In progress | Existing career performance upgrades; no visual customization |
| P01 | In progress | One CC0 low-poly humanoid rig with articulated limbs |
| P02 | In progress | One low-poly model with a face; detailed realistic faces are pending |
| P03 | Not started | — |
| P04 | In progress | One fixed hairstyle on the courier mesh |
| P05 | Not started | — |
| P06 | Not started | — |
| P07 | Not started | — |
| P08 | Not started | — |
| P09 | Not started | — |
| P10 | In progress | Courier rig includes finger joints; additional hand behavior is pending |
| M01 | Verified | Keyboard walking moves the courier and activates the imported walking clip in headless tests |
| M02 | Implemented | Full move input selects the jogging pace and imported running clip |
| M03 | Verified | Sprint pace and animation selection checked headlessly |
| M04 | In progress | Headless jump and landing tested; uses an adapted running clip in the air |
| M05 | Verified | Crouch switches collider, blends an original leg pose and requires headroom before standing |
| M06 | Not started | — |
| M07 | Not started | — |
| M08 | Not started | — |
| M09 | Not started | — |
| M10 | In progress | Cab-door proximity switches back to driving; dedicated entry animation is pending |
| M11 | In progress | Stationary truck exit validates ground and body clearance; dedicated exit animation is pending |
| M12 | Not started | — |
| M13 | Implemented | Courier rotates gradually toward movement direction |
| M14 | Not started | — |
| M15 | Implemented | Core locomotion crossfades and independent crouch pose blend |
| R01 | Not started | — |
| R02 | Not started | — |
| R03 | Not started | — |
| R04 | Not started | — |
| R05 | Not started | — |
| R06 | Not started | — |
| R07 | Not started | — |
| R08 | Not started | — |
| N01 | Not started | — |
| N02 | Not started | — |
| N03 | Not started | — |
| N04 | Not started | — |
| N05 | Not started | — |
| N06 | Not started | — |
| N07 | Not started | — |
| N08 | Not started | — |
| N09 | Not started | — |
| N10 | Not started | — |
| N11 | Not started | — |
| N12 | Not started | — |
| TR01 | Not started | — |
| TR02 | Not started | — |
| TR03 | Not started | — |
| TR04 | Not started | — |
| TR05 | Not started | — |
| TR06 | Not started | — |
| TR07 | Not started | — |
| TR08 | Not started | — |
| TR09 | Not started | — |
| TR10 | Not started | — |
| TR11 | Not started | — |
| TR12 | Not started | — |
| TR13 | Not started | — |
| TR14 | Not started | — |
| TR15 | Not started | — |
| TR16 | Not started | — |
| TR17 | Not started | — |
| TR18 | Not started | — |
| EN01 | Not started | — |
| EN02 | Not started | — |
| EN03 | Not started | — |
| EN04 | Not started | — |
| EN05 | Not started | — |
| EN06 | Not started | — |
| EN07 | Not started | — |
| EN08 | Not started | — |
| EN09 | Not started | — |
| EN10 | In progress | Decorative hills; drivable mountain terrain pending |
| EN11 | In progress | Decorative lake; rivers and swimming pending |
| EN12 | Not started | — |
| EN13 | Not started | — |
| EN14 | Not started | — |
| EN15 | Not started | — |
| EN16 | In progress | Existing scalable directional shadows; no dynamic sun system |
| AU01 | In progress | Existing synthesized engine audio |
| AU02 | In progress | Existing engine pitch modulation |
| AU03 | Not started | — |
| AU04 | Not started | — |
| AU05 | Not started | — |
| AU06 | Not started | — |
| AU07 | Not started | — |
| AU08 | Not started | — |
| AU09 | Not started | — |
| AU10 | Not started | — |
| AU11 | Not started | — |
| AU12 | Not started | — |
| AU13 | Not started | — |
| AU14 | Not started | — |
| AU15 | Not started | — |
| AU16 | Not started | — |
| G01 | Verified | main.gd — original Meridian and optional corridor free roam |
| G02 | Verified | Third-person on-foot movement, jump, crouch, exit and re-entry tested on the route |
| G03 | Not started | — |
| G04 | Not started | — |
| G05 | Not started | — |
| G06 | In progress | One linear courier run; mission framework and failure states pending |
| G07 | In progress | One driveable truck and courier run |
| G08 | Verified | main.gd — existing checkpoint race and AI completion checks |
| G09 | Not started | — |
| G10 | Not started | — |
| G11 | Not started | — |
| G12 | Not started | — |
| G13 | In progress | Existing career credits displayed as LKR on the route |
| G14 | In progress | Existing racing garage vehicle purchases only |
| G15 | Not started | — |
| G16 | Not started | — |
| G17 | Not started | — |
| G18 | Not started | — |
| G19 | Not started | — |
| G20 | Verified | career.gd — existing progression round trip and corrupt primary recovery; no active route save |
| G21 | Verified | sri_lanka_route.gd — ordered delivery gates and single reward, no retry save |
| G22 | Not started | — |
| G23 | Not started | — |
| G24 | Not started | — |
| G25 | In progress | Static route and next stop minimap; no routing graph |
| OP01 | Not started | — |
| OP02 | Not started | — |
| OP03 | Not started | — |
| OP04 | Not started | — |
| OP05 | Not started | — |
| OP06 | In progress | Modular existing building and wheel builders plus repeated materials |
| OP07 | Not started | — |
| OP08 | Not started | — |
| OP09 | Not started | — |
| OP10 | Not started | — |
| OP11 | Not started | — |
| OP12 | Not started | — |
| OP13 | In progress | Primitive static world and vehicle colliders |
| OP14 | Not started | — |
| OP15 | Not started | — |
| OP16 | In progress | Existing low/high graphics choice |
| OP17 | Not started | — |
| OP18 | Not started | — |
| OP19 | Not started | — |
| OP20 | Verified | tests/test_game.gd — headless regression checks only |

## Unfinished release work

The route prototype ships in English. Sinhala and Tamil UI, dialogue and typography remain pending. The remaining human features include NPC schedules and interactions, swimming, stairs, facial animation and the planned appearance variants. The Colombo and Kandy urban networks, production geodata and streaming, local traffic and transport, interiors, extended environmental simulation, complete missions and performance measurements remain pending.
