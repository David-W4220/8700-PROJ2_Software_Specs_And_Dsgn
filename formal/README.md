# Individual formal specification: FR-001 Record Supply Use

Source requirement: `spec.md` on the `cahoy` branch.

Model: `fr001_record_supply_use.als` (Alloy 6 syntax).

## What the model covers

- An accepted use request has a positive whole-number amount no larger than the available usable quantity.
- The selected item's available quantity falls by exactly the accepted amount; other items stay unchanged.
- An accepted change has one audit linking the crew member and the recording time.
- A zero, negative, or excessive use request is rejected, with unchanged inventory and no accepted-use audit record.
- Inventory quantities are never negative.

The model treats recording as a snapshot transition, rather than modeling a complete multi-step application. Recording windows are integer-slot, half-open intervals `[startedAt, endedAt)`. This interval is an explicit modeling assumption, not an operational limit from the original requirement.

## How to check in Alloy Analyzer

1. Open `fr001_record_supply_use.als` in Alloy Analyzer 6.
2. Execute each `run` command. Expected: a satisfying instance for valid use, overuse rejection, negative use rejection, zero use rejection, and using exactly the available quantity.
3. Execute each `check` command. Expected: no counterexamples in the bounded scopes for valid acceptance, no side effects on rejection, exact subtraction, other items unchanged, and matching audit data.
4. Review the instance values and note any parser or solver issues before reporting that the formal model was successfully executed.

## Validation status

The submitted code was reviewed statically. Five specified examples and 400 integer input cases were checked with independent Python arithmetic, but Alloy Analyzer itself was **not executed in this environment**. Accordingly, the run/check outcomes above are expected results, not verified solver results.

## Assumptions

All seven assumptions are documented at the top of the `.als` file. Most importantly, the original FR-001 did not specify how to treat a zero-usage request, so the updated `spec.md` makes it an invalid request and adds an acceptance criterion. The direct 'set quantity' operation in AC-003 and offline syncing are outside this one-behavior model.
