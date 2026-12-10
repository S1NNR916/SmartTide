# OFFLINE-26 HitboxView reference note

Verified the supplied archive (6 unique members, 134782 bytes, CRC PASS, SHA-256 76acbf57cbbed9d50e440c9dd5efc64c9f9288fb769c57e1a2bd64f2aa484336). Main 29983 bytes, SHA-256 271d0da1f4a76d8617a548721ba742841a5cc973748f4dc00d0db4dd7b88a69a. Shape table 393718 bytes, SHA-256 ebe1b3a493263a5920aa6b0b662e7172a2a55ebf365c4891b4e16be00267ef43. Archive filename 1.0.0; source header 0.1.4. No separate license found; redistribution not authorized by supplied evidence. No game-version equivalence established. Author describes generated PhysX actor shapes; supplied counts 15 base-unit paths and 362 shapes are user-provided, not independently enumerated in this limited review.

Bounded static reference findings: _build_entries resolves live Unit.actor and ude:hit_zone(actor), reads breed.hit_zone_weakspot_types; _zone_rgb reads Armor.armor_type; drawing uses current Unit.world_pose. Static authored shape coordinates are not live world geometry. Smart Family already uses native HitZone.get_actor_names/hit_zone_center_of_mass, native weakspot and armor evidence and final exact first-hit zone checks. Native pinned HitZone.hit_zone_center_of_mass averages current actor center-of-mass/position when requested; native missing-zone fallback to center_mass is not weakspot proof. Added only independent nil/callability guards to the existing native readers, not synthetic hitbox logic. Multiple actors can yield an averaged point outside an individual actor, but that is not independently established as a mandatory production defect given existing final native first-hit filtering. Do not copy static meshes or treat reference actor presence as admission.

Full original DEV25 geometry contract remains pending, including exact selected collision_tests, native ray/sphere split, finite result ordering, filters, profile transport and final admission. DEV25 independently eligible but not started as canonical implementation. No new requirements or checklist items. Reference review does not count as a batch.

HITBOXVIEW_REFERENCE_ONLY=YES
HITBOXVIEW_INSTALL=NO
HITBOXVIEW_RUNTIME_DEPENDENCY=NO
HITBOXVIEW_RENDERING=NO
HITBOXVIEW_WEAKSPOT_OVERLAY=NO
HITBOXVIEW_HIDE_ENEMIES=NO
THIRD_PARTY_CODE_REDISTRIBUTION=NOT_AUTHORIZED
THIRD_PARTY_GEOMETRY_TABLE_EMBEDDING=NO
REFERENCE_GEOMETRY_AS_NATIVE_ADMISSION=NO
