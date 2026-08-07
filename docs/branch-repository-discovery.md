# Branch repository discovery

This inventory was completed before the Phase 3 source migration. It covers
the checked-out Phase 2 state at `e049c4c` and is based on repository-wide
search plus the canonical schema, legacy inventory, model, service, screen,
and rules inspection.

## Current branch reads

The direct Firestore branch read implementation is
`lib/services/branch_firestore_service.dart`:

- `getBranchesStream()` reads `branches`, orders by `displayOrder`, and parses
  each document through the legacy-compatible `BranchModel.fromMap` boundary.
- `getActiveBranchesStream()` reads `branches` with a server-side
  `isActive == true` filter and orders by `displayOrder`. No current screen
  calls this method; it is an available legacy API.
- `getActiveBranchesCount()` reads active `branches` documents for the admin
  dashboard count.

The other branch read consumers subscribe to `getBranchesStream()` and filter
or select locally as needed:

- `screens/admin/manage_branches_screen.dart`
- `screens/admin/manage_students_screen.dart`
- `screens/admin/manage_subjects_screen.dart`
- `screens/admin/manage_teachers_screen.dart`
- `screens/admin/manage_timetable_screen.dart`
- `screens/teacher/teacher_attendence_screen.dart`
- `screens/teacher/teacher_students_screen.dart`
- `screens/teacher/teacher_subjects_screen.dart`
- `screens/teacher/teacher_timetable_screen.dart`
- `screens/student/student_dashboard.dart`
- `screens/student/student_profile_screen.dart`
- `screens/student/student_timetable_screen.dart`

`lib/services/admin_dashboard_service.dart` also directly reads
`branches.where('isActive', isEqualTo: true)` to compute the branch statistic.
No other direct `branches` collection read was found in the active Dart source.

## Current branch writes

All current branch writes are implemented by
`BranchFirestoreService` and are invoked by the admin branch-management
screen:

- `addBranch` trims the name, uppercases the code, checks for a duplicate code
  and name, then calls `add()` with legacy `branchName`/`branchCode` fields,
  `isActive`, `displayOrder`, and server timestamps.
- `updateBranch` repeats the client-side duplicate checks and calls `update()`
  with the same legacy aliases plus status and display order.
- `toggleBranchStatus` updates `isActive` and `updatedAt`.
- `deleteBranch` performs three preflight queries against the legacy `branch`
  field in `students`, `subjects`, and `timetable`, then calls `delete()`.

The screen currently exposes all four operations, including permanent delete.
No other screen invokes the branch write methods.

## Direct Firestore calls and legacy service consumers

The legacy service is the only branch-specific Firestore service and is
instantiated directly by `manage_branches_screen.dart` and the twelve read
consumers listed above. The screen itself has no raw collection call, but it
owns the service instance and therefore owns the legacy write path.

`AdminDashboardService` is a separate direct Firestore consumer for the active
branch count. It is outside this phase's selected branch-management flow and
will remain legacy.

The service is also used for non-branch management dropdown reads in the admin,
teacher, and student screens. Those consumers are intentionally not migrated
in Phase 3 because their surrounding repositories and canonical reference
semantics are not yet in scope.

## Fields and aliases

The canonical schema target for `branches/{branchId}` is:

- `code` — display code;
- `codeNormalized` — deterministic normalized uniqueness value;
- `name` — display name;
- `isActive` — soft lifecycle state;
- `displayOrder` — existing deterministic UI ordering field;
- `createdAt` and `updatedAt` — Firestore `Timestamp` values.

The current legacy records and writers use `branchCode` and `branchName` in
place of `code` and `name`. `BranchModel.fromLegacyMap` accepts those aliases
explicitly; canonical serialization already writes `code`, `codeNormalized`,
and `name` rather than the aliases. The current canonical parser requires
`code`, `name`, `isActive`, `displayOrder`, and both timestamps, but the Phase 3
repository boundary must also require and validate `codeNormalized`.

The document ID is authoritative in the Phase 2 schema. The legacy writer uses
an auto-generated Firestore ID and callers already treat that ID as the stable
branch identity. The ID is not duplicated in canonical document fields.

## Identity, uniqueness, and update risks

The current uniqueness logic is not atomic: it queries the legacy
`branchCode` and `branchName` fields before a separate `add()` or `update()`.
Code normalization is trim plus uppercase, so `CSE`, `cse`, and ` CSE ` are
intended to compare equal, but concurrent clients can still pass the preflight
query and create duplicates. The canonical `codeNormalized` field is not
currently written by the legacy service.

Phase 3 will use a deterministic document ID derived from the normalized code
for new canonical branches. Existing auto-ID documents remain readable but
are not moved or migrated by this phase. This gives new creates an atomic
`create()` uniqueness boundary without changing existing document identities.
Because moving an existing auto-ID document would risk orphaning references,
branch code is immutable on update; the repository permits safe name and
display-order updates only.

Branch names are validated as required display text but are not a canonical
uniqueness key. Branch code uniqueness is the authoritative identity rule.

## Deletion and reference risks

The current delete operation is unsafe for several reasons:

- it permanently deletes the branch;
- its related-record checks query `branch`, while active writers commonly use
  `branchId`, so references can be missed;
- it does not inspect either attendance representation;
- it has no transaction spanning reference checks and deletion;
- existing students, teachers, subjects, timetable slots, announcements, and
  attendance records may retain the branch ID.

The Phase 3 repository has no hard-delete API. Deactivation writes
`isActive: false`, preserves the document and references, and permits later
reactivation by an authorized administrator.

## Current security-rule coverage

Phase 1 rules match `/branches/{branchId}` with admin-only read and write
access. `isAdmin()` requires a signed-in user whose UID-owned `users/{uid}`
profile has `role == 'admin'` and `isActive == true`; unauthenticated,
inactive, student, and teacher requests are denied. The current branch match
does not yet validate fields, timestamps, canonical aliases, normalized code,
or hard deletes separately.

Both legacy and canonical attendance paths remain explicitly denied. This
phase must not change those permissions.

## Screens remaining legacy after this phase

Only `screens/admin/manage_branches_screen.dart` is selected for repository
migration. The following consumers continue using the deprecated branch read
adapter after Phase 3:

- admin: `manage_students_screen.dart`, `manage_subjects_screen.dart`,
  `manage_teachers_screen.dart`, and `manage_timetable_screen.dart`;
- teacher: `teacher_attendence_screen.dart`, `teacher_students_screen.dart`,
  `teacher_subjects_screen.dart`, and `teacher_timetable_screen.dart`;
- student: `student_dashboard.dart`, `student_profile_screen.dart`, and
  `student_timetable_screen.dart`;
- dashboard/statistics: `AdminDashboardService`.

They remain follow-up consumers and are not given new branch write access by
this phase.
