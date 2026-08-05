# Current architecture

This document describes the checkout after the Phase 0/1 foundation changes,
including the legacy areas intentionally left in place for later phases.

## Startup and authentication

1. `main()` initializes Firebase with the checked-in generated client options.
2. Initialization failure renders a safe startup error screen; raw exceptions
   are not shown to users.
3. On success, `MyApp` creates `FirebaseAuthRepository`, exposes it through
   `AuthScope`, and starts `AuthGate`.
4. `AuthGate` listens to the Firebase Auth session stream. It shows loading,
   sign-in, account/profile error, or a role destination.
5. `FirebaseAuthRepository` resolves the Firebase UID against
   `users/{uid}`. It validates `role`, `profileId`, `isActive`, and required
   Firestore `Timestamp` fields. Invalid or inactive profiles are signed out.
6. The role in the protected profile—not a route argument or role-selection
   screen—selects the dashboard.

`RoleSelectionScreen` remains only as a deprecated compatibility file and is
not opened by startup or any current authentication path.

## Login and logout

`LoginScreen` validates an email and non-empty password, prevents duplicate
submissions, calls `AuthRepository.signIn`, clears the password controller, and
maps failures to safe messages. It does not query teacher/student records and
does not select a role.

Logout actions in the current dashboard and `PanelLayout` call
`AuthScope.of(context).signOut()`. They no longer push a login or role route.
The auth stream returns the app to `LoginScreen`, and Firebase Auth persists
and restores the session across app restarts.

## Dashboard navigation

- Admin: `AuthGate` builds `AdminDashboard`.
- Teacher: `AuthGate` builds `TeacherDashboard` using the protected
  `profileId` as the compatibility teacher ID and optional protected display
  name.
- Student: `AuthGate` builds `StudentDashboard` using a typed compatibility
  `StudentModel` populated from optional protected profile fields. This adapter
  does not migrate legacy student records.
- Existing dashboard quick-access navigation remains widget-local. A later
  phase will centralize feature routing after the schema is selected.

## Firestore collections and current access paths

| Collection/path | Current readers/writers | Current shape/status |
| --- | --- | --- |
| `users/{uid}` | `FirebaseAuthRepository`, Phase 1 rules | Protected auth profile: role, profileId, isActive, createdAt, updatedAt; optional compatibility display/profile fields. |
| `teachers/{teacherId}` | teacher service and admin screens | Legacy teacher records; admin-only in draft rules; UID linkage is incomplete. |
| `students/{studentId}` | student service and admin/student screens | Legacy student records; admin-only in draft rules; `rollNo`/`rollNumber` mismatch remains. |
| `subjects/{subjectId}` | subject service and admin/teacher screens | Legacy subject records; admin-only in draft rules. |
| `timetable/{slotId}` | timetable service and dashboard/screens | Legacy flat timetable; admin-only in draft rules. |
| `branches/{branchId}` | branch service and admin/student screens | Legacy branch records; top-level admin-only in draft rules. |
| `announcements/{announcementId}` | announcement service and dashboards/screens | Legacy audience fields are inconsistent; admin-only until targeting is typed. |
| `attendance/{lectureId}` | student screens and older attendance service | Old lecture document with `studentAttendance[]`; denied in Phase 1 rules. |
| `branches/{branch}/semesters/{semester}/subjects/{subject}/lectures/{lecture}/attendance/{student}` | newer attendance services/teacher screen | Nested entry structure; denied in Phase 1 rules. |
| `attendanceSessions/{sessionId}/entries/{studentId}` | future canonical target only | Proposed Phase 2 shape; denied in Phase 1 rules. |

Unknown collections have no matching rule and are denied by default.

## Models and services

The existing models under `lib/models/` are still used by the legacy
dashboards/services: announcements, attendance, branches, dashboard stats,
students, subjects, teachers, and timetable. They are not yet canonical.

The existing services under `lib/services/` are:

- `admin_dashboard_service.dart`
- `announcement_firestore_service.dart`
- `attendance_analytics_service.dart`
- `attendance_firestore_service.dart`
- `attendance_service.dart`
- `branch_firestore_service.dart`
- `student_firestore_service.dart`
- `subject_firestore_service.dart`
- `teacher_firestore_service.dart`
- `timetable_firestore_service.dart`

`attendance_service.dart` and `attendance_firestore_service.dart` write the
newer nested attendance structure. Student screens still read the old top-level
array structure. Phase 1 does not alter either structure.

The new auth data layer is isolated under `lib/auth/`: typed domain objects,
`AuthRepository`, the Firebase implementation, and `AuthScope`. Presentation
widgets call that abstraction for sign-in/sign-out; they do not access
FirebaseAuth directly.

## Screens that query Firestore directly

The following screens still bypass repositories and are intentionally deferred:

- `lib/screens/student/student_dashboard.dart`
- `lib/screens/student/student_attendance_screen.dart`
- `lib/screens/admin/manage_students_screen.dart`
- `lib/screens/admin/manage_subjects_screen.dart`
- `lib/screens/admin/manage_teachers_screen.dart`
- `lib/screens/admin/manage_timetable_screen.dart`
- `lib/screens/teacher/teacher_students_screen.dart`

Other screens use the legacy service classes, so service usage does not yet
mean the whole feature is repository-backed.

## Rules and tests

`firestore.rules` now has helper functions for signed-in status, protected user
profile, active account, admin/teacher/student roles, and profile ownership.
User role changes are protected; attendance paths are denied until ownership
and schema are resolved. Admin access to legacy management collections is
explicit and narrow by collection, while teacher/student access to those legacy
records remains denied.

Flutter tests in `test/widget_test.dart` cover typed profile validation, login
validation/submission, safe failure messages, auth restoration/role routing,
disabled-account UI, client-role escalation resistance, and repository-backed
logout. The 8 emulator rule tests under `test/rules/` pass locally against the
Firestore Emulator Suite.

## Platform support

Android and web have generated Firebase options. iOS, macOS, Linux, and Windows
folders exist as Flutter boilerplate, but `DefaultFirebaseOptions` throws for
those targets. They are unsupported until platform Firebase configuration and
build verification are added.
