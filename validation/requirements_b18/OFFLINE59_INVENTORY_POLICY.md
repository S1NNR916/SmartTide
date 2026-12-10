# OFFLINE59 authoritative inventory policy

User requirements supersede conflicting historical rules only. Implementation PARTIAL_SOURCE; acceptance NOT_ATTEMPTED.

## 2. Authoritative new weapon acquisition policy

The following user requirements supersede conflicting historical BetterInventory policies, acceptance cases and manual-only restrictions.

Primary economic objective: minimize unnecessary Ordo Dockets expenditure.

Maintain one preferred verified BestDump #1 GodRoll per applicable Mk for every enabled operative.

- Missing Mk: acquire the first GodRoll regardless of Power.
- Once collection coverage exists, additional replacement or ordinary Mastery purchases require Power >=300.
- Explicit Mastery progression exceptions below may use cheaper lower-Power weapons.
- Prefer free owned-family Mk reassignment and economical owned-item upgrading before purchasing another item.
- Compare each offer against the best existing exact-Mk keeper AND the weakest compatible coverage link across all legally assignable family marks.
- Reuse smart_replacement_target, canonical43 and assign46 rather than creating another competing planner.
- Optimize the resulting entire family assignment. Never justify a redundant purchase solely by comparing against a disposable weak duplicate.
- Preserve one physical keeper per target, exact native Mk eligibility and projected BestDump validation.

Use actual purchase and remaining completion costs. Prioritize net Docket savings while preserving material reserve safeguards. Never treat unknown costs as zero.

## 3. Ordinary weapon retention and retirement

Retain ordinary non-GodRoll weapons until a verified GodRoll of the same exact Mk with Power >=300 is actually present and assigned.

A purchase receipt, projected donor or GodRoll below 300 is insufficient.

After the threshold is satisfied, unnecessary ordinary weapons become eligible for Mastery or sale.

For redundant GodRolls, first check useful family reassignment and required collection coverage.

When Mastery remains incomplete, use verified eligible surplus for XP. When Mastery is complete, sell unnecessary surplus.

The Power-500 XP-overkill restriction applies only to valuable GodRolls. Ordinary non-GodRoll Power-500 weapons may be sacrificed even when only a small amount of XP remains.

Never sacrifice the sole required GodRoll keeper.

## 4. Favorites, locks and dynamic build migration

Favorite status, whether manual, automatic or legacy, must not independently prohibit otherwise authorized surplus retirement, replacement or Mastery.

Remove the distinction as an economic admission veto. Preserve existing favorite metadata for retained items.

Equipped items, saved presets, Loadout Vault, PenanceAdvisor references, customizations and native lock state must not create permanent acquisition or migration exclusions.

Use existing dynamic migration architecture to:

- Prepare and verify the replacement.
- Reassign all affected references.
- Update current equipment.
- Preserve relevant favorite/customization metadata.
- Confirm authoritative readback.
- Retire the obsolete item only after successful migration.

Where a native lock must be changed, use only a supported native operation scoped to the verified retirement candidate. Never bypass backend restrictions.

Actual unresolved mutations and unknown ownership remain transaction safety fences. Reconcile them through existing ledgers; no duplicate POST, blind retry or destructive retirement with unresolved references.

Do not globally weaken unrelated quick-discard or account safety guards.

Enable automatic_non_godroll_migration32 and applicable dynamic preset migration by default. Existing one-time profile32 initialization is insufficient for previously initialized installations. Provide a versioned policy migration and consistent UI defaults without resetting unrelated settings.

## 5. Economical Mastery acquisition

When native Mastery prevents reaching Power 400 or above, allow purchasing the cheapest suitable weapons needed to unlock the relevant native expertise milestone.

Also allow purchasing weapons to finish Mastery level 20, including when only minimal positive XP is missing.

These are explicit exceptions to the ordinary additional-purchase Power >=300 rule and collection-first sequencing where progression requires them.

Use exact native milestones, available owned surplus, actual sacrifice eligibility, same-family XP and current store quotes.

Minimize total net Dockets required to reach the specific milestone, including necessary rarity preparation and verified useful XP. Avoid unnecessary paid material preparation.

Use existing BetterInventory_mastery_global146, BetterInventory_h40_mastery117 and mastery_economy123 production paths.

Remove mandatory second-offer, historical-comparison, minimum-XP and indefinite wait-for-better-offer conditions for these authorized progression purchases.

A single currently available verified economical offer can qualify. Allow several sequential purchases when needed, with fresh quotes and actual XP readback after each transaction.

Stop immediately when the milestone is reached. No speculative stockpiling.

Preserve existing operation-specific currency reserves and native affordability. Report actual reserve blockers separately from removed economic waiting rules.

## 6. Separate GodRoll ownership from H40 trait readiness

For Sister Novitiate (dauntless) and Hive Scum autogun_p3_m3, unresolved H40 perk/blessing targets must NOT block:

- Verified GodRoll classification.
- Acquisition.
- Free Mk reassignment.
- Replacement and dynamic build migration.
- Ordinary native rarity and Power progression.

Only automatic perk/blessing configuration remains held until exact approved targets and live applicability are available.

Current target_cache46/entry_cost46 in BetterInventory_godroll_replacement_policy.lua incorrectly make full H40 trait readiness an acquisition prerequisite.

Separate verified ownership/acquisition economics from optional trait completion quotes.

Use a consistent comparable verified Power/rarity cost basis when trait targets remain unresolved. Do not invent targets, assume free trait costs or require unknown future T4 completion before purchase.

Apply the same separation throughout store planning, assignment, replacement validation, inventory migration and retirement.

Preserve exact native item identity, five-stat GodRoll verification and genuinely unresolved dump-profile safeguards.

Do not claim provisional profiles have approved perks or blessings.

## 7. GodRoll Curio rarity-only progression

Supersede HOTFIX60 manual-only Curio rarity policy.

Automatically upgrade ALL verified owned GodRoll Curios to maximum native rarity (Transcendent/orange, rarity 5), not only newly purchased or equipped items.

Use existing native upgrade_gadget_rarity, exact cost quotes, reserves and durable receipt/readback ownership.

Discover existing eligible Curios and reconcile previously queued operations.

Disable automatic Curio perk selection, replacement, copying, rerolling and blessing operations, including previous T4-clone paths that conflict with this policy.

No separate Power/Expertise modification.

Native traits/perks inherently granted by consecration are accepted as native results; never issue additional trait mutations to complete them.

Maximum rarity is the completion condition, not three selected T4 perks.

Reconcile BetterInventory_curio_crafting_policy60, BetterInventory_curio_consecration, BetterInventory_curio_t4_finish36, BetterInventory_godroll_lifecycle and all existing production callers.

## 8. Implementation and acceptance

Implement the policy end-to-end across store discovery, family assignment, purchase admission, lifecycle, mastery planner, cleanup, transaction guards and settings.

Update authoritative requirements to supersede only conflicting historical rules.

Add finite static acceptance definitions covering:

- Missing Mk below 300; replacement at 299/300.
- Ordinary retention before/after verified exact-Mk GodRoll 300.
- Cross-Mk assignment and redundant duplicate rejection.
- Manual/automatic favorites and dynamic multi-preset replacement.
- Native lock and unresolved transaction handling.
- Non-GodRoll Power-500 sacrifice with minimal remaining XP.
- Cheapest Mastery cap/level20 purchases, including below-300 and single-offer cases.
- Novitiate and autogun_p3_m3 acquisition with H40 trait-only holds.
- Existing and new GodRoll Curio rarity-only progression.
- No automatic Curio trait or Power operations.
- Versioned setting migration.

All executable acceptance remains NOT_ATTEMPTED.

