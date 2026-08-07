# Repository pattern

Phase 3 establishes the repository pattern with one complete Branch vertical
slice. The pattern keeps Firestore access, schema parsing, failure mapping, and
screen state ownership separate without introducing a global service locator or
a general-purpose state framework.

## Responsibilities

`BranchRepository` is the application contract. It exposes typed branch models,
deterministic reads, safe create/update/status operations, and null-versus-
not-found behavior. It has no `BuildContext`, presentation types, role
arguments, or raw Firebase exceptions. Hard delete is not part of the public
contract.

`FirestoreBranchRepository` owns the Firestore collection reference,
transactions, server timestamps, compatibility parsing, and Firebase failure
mapping. It relies on the authenticated Firebase session; authorization is not
accepted as a method argument and is ultimately enforced by Firestore rules.

`BranchModel` is the serializer boundary. Canonical reads require `code`,
`codeNormalized`, `name`, `isActive`, `displayOrder`, and Firestore timestamp
values. Legacy aliases (`branchCode` and `branchName`) are accepted only by
the explicitly named compatibility parser. Canonical writes contain no legacy
aliases.

`BranchManagementController` owns the branch-management stream subscription,
loading/empty/failure state, input validation, operation state, duplicate
submission prevention, and disposal. It maps failures to safe messages without
knowing about widgets or navigation.

The widget owns layout, form controls, confirmation dialogs, retry affordances,
status labels, and snackbars. It does not instantiate `FirebaseFirestore`, call
the legacy service, or decide authorization.

## Dependency injection

The production app constructs `FirestoreBranchRepository` after Firebase
initialization and supplies it through `BranchRepositoryScope`, an inherited
scope alongside the existing authentication scope. `ManageBranchesScreen`
also accepts an optional repository for tests. This keeps production and test
dependencies explicit without a mutable singleton or a second DI framework.

## Identity and uniqueness

Input normalization trims and uppercases branch codes and validates the result
against the canonical format. New canonical branches use the normalized code
as the document ID. A transaction reads that document and creates it only when
it does not exist, so equivalent canonical creates cannot overwrite one
another. A compatibility preflight also checks normalized legacy `branchCode`
values so a known legacy record is not duplicated.

Existing auto-ID legacy documents are not moved in this phase. Because moving a
branch would risk orphaning references, branch code is immutable after
creation. The repository allows safe name and display-order changes only for a
canonical record. A future controlled migration can decide how to reconcile
legacy auto-ID records and references.

## Lifecycle and rules

Branches are soft-deactivated with `isActive: false`; reactivation uses the
same status method. `updatedAt` is a server timestamp. No client flow can hard
delete a branch, and the deprecated adapter maps its old delete method to
deactivation for compatibility.

Firestore rules remain the authorization boundary. Only an active admin can
read, create, update, or change branch status. New canonical creates require
the normalized code document ID, the exact canonical field set, valid field
types, and server timestamps. Updates preserve `createdAt`, keep code and
`codeNormalized` immutable, accept only name/status/display-order plus
`updatedAt`, and require a server `updatedAt`. Deletes are denied. Attendance
rules remain denied.

## Testing strategy

Pure model and repository tests cover normalization, canonical serialization,
malformed data, typed failure mapping, soft-delete compatibility, and
controller behavior. Controller tests cover stream loading, empty and failure
states, validation, duplicate errors, update/status operations, double-submit
prevention, and subscription disposal. Widget tests cover safe messages,
forms, inactive status, confirmation, reactivation, and successful display.

The Firestore rules suite runs against the Firestore emulator and covers admin
branch lifecycle operations, field/timestamp protection, role denial,
normalized ID policy, hard-delete denial, and the unchanged attendance denial.
No test targets a production Firebase project.

## Future repositories

Student, teacher, subject, timetable, announcement, and future attendance
repositories should repeat this shape:

1. document the canonical collection and legacy aliases before editing source;
2. define a typed interface with explicit missing-document semantics;
3. parse through a strict canonical serializer boundary;
4. normalize and validate inputs centrally;
5. use transactions or another atomic identity strategy for uniqueness/conflict
   keys;
6. map backend/schema errors to safe typed failures;
7. provide the implementation through an explicit scope or constructor;
8. keep controller/view-model ownership separate from widgets; and
9. test the repository against the emulator and rules before migrating one
   focused screen.

Attendance repositories must wait for the separately authorized attendance
phase. This Branch slice does not enable attendance access, migrate documents,
or begin that work.
