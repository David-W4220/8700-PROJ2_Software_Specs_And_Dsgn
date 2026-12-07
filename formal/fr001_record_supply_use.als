/*
  CSCI 8700 Project 2 - Individual formal specification
  FR-001: Record Supply Use (cahoy/spec.md)

  Requirement: An accepted, positive supply-use request cannot exceed the
  available usable amount. It subtracts the usage from the target item only
  and records the crew member and time. An invalid request is rejected
  without changing any inventory quantity or making an accepted-use audit.

  Explicit assumptions beyond the original FR-001:
  A1. Stock and usage are whole-number units; fractional quantities are out of scope.
  A2. Recording zero usage is rejected (the original requirement was unclear).
  A3. Each request is atomic; no concurrent change happens within a snapshot pair.
  A4. Requests come from authenticated crew members; authorization is out of scope.
  A5. A recording has an integer-slot window [startedAt, endedAt), half-open.
      The audit timestamp is startedAt. No real-time duration is specified.
  A6. Each accepted request has one audit; invalid requests have no accepted audit.
  A7. The model covers record-use changes, not an independent 'set quantity' action.

  The finite Alloy scope limits test quantities. 6 Int covers -32 through 31;
  it is NOT a real inventory capacity requirement.
*/

// A1: Use Alloy integer comparisons and subtraction for whole-number quantities.
open util/integer

// FR-001: An inventory item is the supply whose amount may be changed.
sig Item {}

// FR-001: The system records which crew member requested accepted usage.
sig CrewMember {}

// FR-001 and A1: A snapshot maps each item to exactly one integer quantity.
sig InventoryState {
  // FR-001: Track current usable amount for each item in a snapshot.
  usable: Item -> one Int
}

// FR-001 and A5: A crew member asks to use an item during a half-open time window.
sig UseRequest {
  // FR-001: Requested item.
  item: one Item,
  // FR-001 and A1: Whole-number amount requested for use.
  amount: one Int,
  // FR-001: Crew member making the request.
  actor: one CrewMember,
  // A5: Inclusive beginning of the integer-slot recording window.
  startedAt: one Int,
  // A5: Exclusive end of the integer-slot recording window.
  endedAt: one Int
}

// FR-001: A request either is accepted or is rejected.
abstract sig Decision {}
// FR-001: The operation was valid and changed the item's usable quantity.
one sig Accepted extends Decision {}
// FR-001: The operation was invalid and did not change the stock.
one sig Rejected extends Decision {}

// FR-001 and A6: Accepted usage records an item, amount, actor, and time.
sig UsageAudit {
  // FR-001: The item whose use was recorded.
  item: one Item,
  // FR-001: How much was actually recorded as used.
  amount: one Int,
  // FR-001: Who recorded the change.
  actor: one CrewMember,
  // FR-001 and A5: When the recording started.
  recordedAt: one Int
}

// FR-001 and A3: One attempt links the before/after snapshots and result.
sig InventoryChange {
  // FR-001: Quantity before attempting usage.
  pre: one InventoryState,
  // FR-001: Quantity after attempting usage.
  post: one InventoryState,
  // FR-001: Input provided by the crew member.
  request: one UseRequest,
  // FR-001: Accepted or rejected decision.
  decision: one Decision,
  // FR-001 and A6: An audit is attached only if the use was accepted.
  audit: lone UsageAudit
}

// Domain Rule and FR-001: No saved item quantity may be negative.
fact NonnegativeQuantities {
  all s: InventoryState, i: Item | s.usable[i] >= 0
}

// A5: Recording windows are half-open [startedAt, endedAt) with positive length.
fact ValidRecordingWindows {
  all r: UseRequest | r.startedAt < r.endedAt
}

// FR-001 and A2: Valid usage is positive and no greater than available stock.
pred validUse[c: InventoryChange] {
  c.request.amount > 0
  c.request.amount <= c.pre.usable[c.request.item]
}

// FR-001 and AC-001: Accepted usage subtracts only the requested amount.
pred acceptedUse[c: InventoryChange] {
  // FR-001: The request passes the quantity validation.
  validUse[c]
  // FR-001: The operation is marked accepted.
  c.decision = Accepted
  // FR-001: Accepted usage subtracts exactly the requested amount.
  c.post.usable[c.request.item] = sub[c.pre.usable[c.request.item], c.request.amount]
  // A3: Updating one item leaves every other item's quantity unchanged.
  all other: Item - c.request.item |
    c.post.usable[other] = c.pre.usable[other]
  // FR-001 and A6: An accepted operation creates a single audit.
  one c.audit
  // FR-001: The audit records the affected item.
  c.audit.item = c.request.item
  // FR-001: The audit records the requested amount.
  c.audit.amount = c.request.amount
  // FR-001: The audit records who made the change.
  c.audit.actor = c.request.actor
  // FR-001 and A5: The audit records the start of the request window.
  c.audit.recordedAt = c.request.startedAt
}

// FR-001, AC-002 and A2: Reject negative, zero, or excessive usage.
pred rejectedUse[c: InventoryChange] {
  // FR-001: The request fails at least one quantity check.
  not validUse[c]
  // FR-001: The system rejects the request.
  c.decision = Rejected
  // AC-002: Rejecting the request must leave every item's quantity unchanged.
  c.post.usable = c.pre.usable
  // A6: Rejected requests have no accepted-use audit.
  no c.audit
}

// FR-001: Every modeled inventory change follows one of the two outcomes.
fact InventoryUseRules {
  all c: InventoryChange | acceptedUse[c] or rejectedUse[c]
}

// A6: Each accepted-use audit belongs to exactly one modeled change.
fact NoUnattachedOrSharedAudits {
  all a: UsageAudit | one c: InventoryChange | c.audit = a
}

// AC-001: A valid use of 3 out of 12 packs leaves 9 packs.
pred ValidUseExample {
  some c: InventoryChange | {
    c.pre.usable[c.request.item] = 12
    c.request.amount = 3
    c.post.usable[c.request.item] = 9
    c.decision = Accepted
  }
}

// AC-002: Attempting to use 5 out of 4 packs is rejected, preserving 4.
pred OveruseRejectedExample {
  some c: InventoryChange | {
    c.pre.usable[c.request.item] = 4
    c.request.amount = 5
    c.post.usable[c.request.item] = 4
    c.decision = Rejected
  }
}

// FR-001: A negative usage amount cannot be recorded.
pred NegativeUseRejectedExample {
  some c: InventoryChange | {
    c.pre.usable[c.request.item] = 4
    c.request.amount = -1
    c.post.usable[c.request.item] = 4
    c.decision = Rejected
  }
}

// A2: Zero usage is explicitly rejected.
pred ZeroUseRejectedExample {
  some c: InventoryChange | {
    c.pre.usable[c.request.item] = 4
    c.request.amount = 0
    c.post.usable[c.request.item] = 4
    c.decision = Rejected
  }
}

// FR-001: Using exactly the available 4 packs is valid and leaves 0.
pred ExactStockUseExample {
  some c: InventoryChange | {
    c.pre.usable[c.request.item] = 4
    c.request.amount = 4
    c.post.usable[c.request.item] = 0
    c.decision = Accepted
  }
}

// FR-001: Accepted usage cannot subtract a negative or excessive amount.
assert AcceptedUseIsValid {
  all c: InventoryChange |
    c.decision = Accepted implies validUse[c]
}

// AC-002: Rejection never changes inventory or creates an accepted-use audit.
assert RejectedUseKeepsInventory {
  all c: InventoryChange |
    c.decision = Rejected implies
      (c.post.usable = c.pre.usable and no c.audit)
}

// FR-001: Accepted usage reduces the targeted quantity by exactly the used amount.
assert AcceptedUseSubtractsExactly {
  all c: InventoryChange |
    c.decision = Accepted implies
      c.post.usable[c.request.item] =
        sub[c.pre.usable[c.request.item], c.request.amount]
}

// A3: Recording use for one item cannot change another item's stock.
assert OtherItemsStayTheSame {
  all c: InventoryChange |
    all other: Item - c.request.item |
      c.post.usable[other] = c.pre.usable[other]
}

// FR-001: Accepted usage has a matching audit with the actor and timestamp.
assert AcceptedUseIsAudited {
  all c: InventoryChange |
    c.decision = Accepted implies
      (one c.audit and
       c.audit.actor = c.request.actor and
       c.audit.recordedAt = c.request.startedAt)
}

// AC-001: Find an accepted 12 - 3 = 9 example within a bounded scope.
run ValidUseExample for 5 but exactly 1 Item, exactly 1 CrewMember, exactly 1 UseRequest, exactly 1 InventoryChange, 6 Int

// AC-002: Find a rejected 4 - 5 (overuse) example within a bounded scope.
run OveruseRejectedExample for 5 but exactly 1 Item, exactly 1 CrewMember, exactly 1 UseRequest, exactly 1 InventoryChange, 6 Int

// FR-001: Find a negative-usage rejection example.
run NegativeUseRejectedExample for 5 but exactly 1 Item, exactly 1 CrewMember, exactly 1 UseRequest, exactly 1 InventoryChange, 6 Int

// A2: Find a zero-usage rejection example.
run ZeroUseRejectedExample for 5 but exactly 1 Item, exactly 1 CrewMember, exactly 1 UseRequest, exactly 1 InventoryChange, 6 Int

// FR-001: Find a legal use of all remaining stock.
run ExactStockUseExample for 5 but exactly 1 Item, exactly 1 CrewMember, exactly 1 UseRequest, exactly 1 InventoryChange, 6 Int

// FR-001: Verify that all accepted requests were valid in the bounded scope.
check AcceptedUseIsValid for 5 but 2 Item, 6 Int

// AC-002: Verify rejected requests do not alter quantities or create an audit.
check RejectedUseKeepsInventory for 5 but 2 Item, 6 Int

// FR-001: Verify an accepted request subtracts the exact amount.
check AcceptedUseSubtractsExactly for 5 but 2 Item, 6 Int

// A3: Verify other item quantities do not change on an attempted use.
check OtherItemsStayTheSame for 5 but 2 Item, 6 Int

// FR-001: Verify every accepted request has a matching actor/timestamp audit.
check AcceptedUseIsAudited for 5 but 2 Item, 6 Int
