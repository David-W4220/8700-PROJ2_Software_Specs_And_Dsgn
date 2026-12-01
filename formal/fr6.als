
/* project 2 formal specification of FR6
* assumptions made for this model:
* A1: A state transition is represented by separate pre-state and post-state snapshots
* A1: Separate pre-state and post-state snapshots represent the same mission. (CargoManifest identifies that)
* A2: integer times for recording submission, dispatch, and edit time due to request edits
* A3: "Before dispatch" means meaning submittedAt <= editAt and editAt < dispatchAt 
* A4: models status and timing transitions only
*
* domain model: relevant mission statuses include Draft, Submitted, Approved, Shipped.
* Received and Cancelled are excluded due to out of scope for this behaviour
*/

abstract sig MissionStatus {}
one sig Draft, Submitted, Approved, Shipped extends MissionStatus {}

//  FR6 & A1: a mission state tracks its cargo manifest and lifecycle status.
sig MissionState {
    //  FR6: a manifest is associated with the mission state.
    manifest: one CargoManifest,
    //  FR6: mission status changes when a submitted or approved manifest is edited.
    status: one MissionStatus
}

//  FR6: cargo manifest referenced by mission states and edit requests.
sig CargoManifest {}

//  FR6 & A2: an edit request with integer time slots.
sig ManifestEdit {
    //  FR6: the edit targets a specific cargo manifest.
    manifest: one CargoManifest,
    //  A2: integer slot when the manifest was submitted.
    submittedAt: one Int,
    //  A2: integer slot when dispatch is scheduled.
    dispatchAt: one Int,
    //  A2 & FR6: integer slot when the edit occurs.
    editAt: one Int
}

//  FR6 & A3: editing a Submitted or Approved manifest in [submittedAt, dispatchAt)
// keeps the same manifest and returns the mission status to Draft.
pred editBeforeDispatch[preState, postState: MissionState,    request: ManifestEdit] {
    //  FR6: edit applies to the current state's manifest.
    preState.manifest = request.manifest
    //  FR6: only Submitted or Approved manifests trigger this transition.
    preState.status in Submitted + Approved
    //  A3: submission slot must come before dispatch slot.
    request.submittedAt < request.dispatchAt
    //  A3: edit slot is at or after submission (half-open interval start).
    request.submittedAt <= request.editAt
    //  FR6 & A3: edit slot is strictly before dispatch (half-open interval end).
    request.editAt < request.dispatchAt
    //  FR6: the same manifest remains associated with the mission.
    postState.manifest = preState.manifest
    //  FR6: mission returns to Draft after a valid pre-dispatch edit.
    postState.status = Draft
}

// FR6: any transition satisfying editBeforeDispatch results in Draft status.
assert PreDispatchEditReturnsMissionToDraft {
    all preState, postState: MissionState, request: ManifestEdit |
        editBeforeDispatch[preState, postState, request]
        implies postState.status = Draft
}

// FR6 & A3: a valid pre-dispatch edit on an Approved manifest.
pred ValidPreDispatchEditExample {
    some preState, postState: MissionState, request: ManifestEdit |
        preState.status = Approved
        and request.submittedAt = 1
        and request.dispatchAt = 4
        and request.editAt = 2
        and editBeforeDispatch[preState, postState, request]
}

// Run example for a valid pre-dispatch edit.
run ValidPreDispatchEditExample for 4 but 4 Int
// Check that the assertion holds with no counterexamples in scope.
check PreDispatchEditReturnsMissionToDraft for 4 but 4 Int
