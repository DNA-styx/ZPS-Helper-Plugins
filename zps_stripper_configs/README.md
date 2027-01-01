# ZPS Stripper Configs

Stripper:Source map configs that fix or adjust entities on Zombie Panic: Source maps. They change the map for everyone, not only bots.

## Requirements

- SourceMod
- Stripper:Source (SourceMod plugin version)

## Install

1. Copy the `.cfg` for each map you run to `addons/sourcemod/configs/stripper/maps/`
2. Change map. Stripper applies the config when the map loads.

## Maps

| Map | Change |
|---|---|
| `zpo_abandoned_base_r2` | Survivor-only damage filter on the basement gas breakable (hammerid 183399), so zombies cannot release the gas early. |
| `zpo_area41_v7f` | Freezes the start-area ammo crate (hammerid 2286744) so zombies cannot push it away. It can still be broken open. |
| `zpo_cabin_outbreak_dfr_v5` | Horde server: kitchen shelves (`kitchen_shelf001a`, 11) and counters (`kitchen_counter001d`, 2) made breakable with 500 health, so zombies can break through barricades. |
| `zpo_church_bloodmoon_a3` | Horde server: kitchen shelves (`kitchen_shelf001a`, 30), desks (`controlroom_desk001a`, 7), counters (`kitchen_counter001d`, 7) and file cabinets (`controlroom_filecabinet002a`, 2) made breakable with 500 health, and 11 door panels (the 6 `churchWoodDoors` and the `genBackDoor`, `bunkerDoor`, `cryptDoor`, `cryptDoor2`, `cryptDoor3` panels) set to 750 health, so zombies can break through barricades. |
| `zpo_darkcult_v28` | Lever beacons show one at a time as each lever becomes next (lift bottom, `ls4`, `ls5`, then the ritual levers); the secret passage beacon `o5` is shown to zombies only. |
| `zpo_dayofthedead_v3` | `Chopper_Train` fires `OnUser1` when the takeoff countdown starts, for NavBot. |
| `zpo_deadandbreakfast_r4a` | Moves the secret switch behind the picture (`secretbutton`, hammerid 108414) forward out of its wall recess, so bots can `+use` it. |
| `zpo_dread_hollow_f2` | Survivor beacons: battery (close range, removed when collected), exit door in the house (close range), and the pump switches (on when the pump room is reached, each removed when pressed). |
| `zpo_hoarfrost_b1_b2` | When the battery is picked up and the padlock breaks, the two hinged sewer doors (`sewer_door1`, `sewer_door2`) are moved to their open position and stay there, so bots can get through to the boat. "Basement" beacon on the west door (`frozen_door1`) from when the snow walls break until the basement is reached. Valve outline (seen through walls, from its furthest spawn spot once the fire is lit; from anywhere on the map after its first pickup) until delivered. Battery outline from anywhere on the map from power on until delivered. |
| `zpo_kingsburg_v41` | Adds the `dna_exit_blocker` marker, removed when the generator defence ends on both the tracks and tunnel rounds, for the survivor nav blocker volumes. Three button moves (inside `kdoor1`, the gas station window and the lower cable car call button) are commented out: uncomment them if the server runs the upstream NavBot main build, which cannot use buttons recessed in a wall. Hinged physics doors: the station building and `4228 4448` pairs are removed when their outer barricade breaks, the gas station pair (`DP7`, `DP8`) has 1000 health and breaks to zombies only, and the door at the top of the cable car (`DP94`) has 500 health and breaks to survivors only. Tunnel power: adds a beacon on the power wheel ("Turn me!") and one on the train door button ("Press me!") that only shows while the wheel is fully turned. Fixes the blue barrel outside the station building in place. Lowers the boards on both station building doorways by 12 units so zombie bots hit them instead of the door behind. |
| `zpo_lake_legends_sfr_v11` | Horde server: hinged doors (750 health) and the physboxes attached to them (200) made breakable by zombies only; shelves, desks and counters made breakable with 500 health. Radio pickup, key pickup and rescue radio buttons survivor only (a zombie press resets the button). Chopper: rotors start when the radio is used, wind down on landing and spin up again when the first survivor boards, with matching rotor sound; leaves 60 seconds after boarding with an on-screen message; each survivor still on board at the end of the flight escapes individually and the round carries on. Rescue radio beacon reads "Defend" for zombies. Adds a hidden state marker for the warehouse blade trap, for NavBot. |
| `zpo_nests_v5` | Removes the 3rd and 4th floor swing doors that blocked bots, adds red capture circles at the nest hold points (removed when a nest closes or the map removes it at random), and rewrites the anti-camp timer messages. |
| `zpo_noexit_h2` | Removes the `police.mdl` prop (hammerid 250020), whose `idleonfire` sequence caused an intermittent map-load crash. |
| `zpo_quarentena_dc_v3` | Apartment door `apt_doors_01` (top floor, beside the stairs) opens one way only. |
| `zpo_residentevil_mov_zb_dc6` | Double doors `DD_00` (hammerids 286785, 286830) spawn open; on-screen message when the train departure countdown starts (`tb1`); Dining Hall B containment brush (`containment`) always solid, so bots path round it. |
| `zpo_shreddingfield` | Removes the market exit doorway blocker (`tempbrush2`), which left the exit blocked for the rest of the round if the door was destroyed instead of opened. |
| `zpo_spacedead_b4` | Legacy map (pre-3.0 team numbers): team swapped on `zombie-damage-filter`, `humans-win-filter` and `Zombie-only`, so survivors can win at the dropship and only zombies damage the hangar generators. Centre-screen objective text orange and shown for 5 seconds. "Press me" beacons on the com button (follows it to its random spot) and the hangar entrance button. |
| `zpo_snowbound_dc_v3` | Cable cars `tram1`/`tram2` deal crush damage, so players can't block them; the bottom-station `barricadedoor` doors swing the other way; each car stops its own motor sound on arrival, and the CAR1 lever plays its own groan. |
| `zpo_terminal_vf1` | Door at -424 600 -624 (hammerid 16890) opens one way only; the area portal window brush (`brush_areaportalwin1`) disabled when the gates open, as it still blocked the doorway; when the bus is destroyed the bus beacons are removed, and the shortened "Yes!! We destroyed the bus!" message shows only on the zombie win; on the metro escape (plan B) the parking lot zombie teleport sprite stays on and zombies get "Stop them escaping on the metro!". |
| `zpo_tommipanic_zb_v12` | Breaking the padlock (`pl1`) removes the fence gate (`bd1`) and its fence prop (`pd2`); three doors that crushed bots (hammerids 1445218, 1445226, 1539916) stay open and lock once fully opened. On-screen checklist for survivors of the six items to find, red until found and then green, with a centre-screen message for each item, replacing the map's own "found" messages. |
| `zpo_trainescape_v5b_fix` | Survivor-only objective beacons from the sewer entrance to the escape, shown as each objective becomes next. Adds the `filter_human` filter the map uses but never defines, so only survivors set off its triggers. |
| `zps_apartment_block_v2b` | Horde server: furniture set to `minhealthdmg 9999` (dressers `prop_raid_armoire`, tables, shelves, couches, cabinets, vanity, TV stands) changed to `prop_physics_override` with 500 health; health-0 refrigerator, bathtub and cabinet set to 500 health, so zombies can break through barricades. The 9 wooden doors (`door_zps_wood`) go from 500 to 750 health. Window boards and the east stairwell blockade unchanged. |
| `zps_isolated_v2` | Horde server: doors `door1`, `door2`, `door3` set to 750 health, their `filter_zombie` damage filter fixed from team 2 to team 3 (old-map team mix-up), so only zombies can break them; health-0 shelves (`furnitureshelf001a`, 3) set to 500 health; a shelf, drawer and dresser with `minhealthdmg` 1000/10000 set to `minhealthdmg 0`; window boards (`wood_board05a`, 2; `wood_board06a`, 6) set to 200 health. |
