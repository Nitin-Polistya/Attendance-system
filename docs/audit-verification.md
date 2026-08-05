# Audit verification

The attached audit was read in full and checked against the current checkout
before the Phase 0/1 changes. The repository has one initial commit and a
pre-existing, uncommitted `README.md` edit. The attached audit file is outside
this checkout and is not tracked here.

| Audit finding | Severity | Affected files | Verification against source | Status | User-facing impact | Security/data risk | Proposed repair phase |
| --- | --- | --- | --- | --- | --- | --- | --- |
| No real authentication; password ignored and ID/roll lookup used | Critical | `lib/screens/login_screen.dart`, `lib/services/teacher_firestore_service.dart`, `lib/services/student_firestore_service.dart` | The old login called `loginTeacher(enteredId)`/`loginStudent(enteredId)` and never passed `_passwordController.text`. | Confirmed; replaced in Phase 1 | Anyone with an ID/roll number could enter a dashboard. | User impersonation and no trustworthy session. | Phase 1 |
| Client-selected admin role grants access | Critical | `lib/screens/role_selection_screen.dart`, `lib/screens/login_screen.dart`, `lib/main.dart` | Startup opened role selection and the admin branch navigated directly to `AdminDashboard`. | Confirmed; role screen is now deprecated and unreachable from startup. | A user could self-select admin. | Privilege escalation. | Phase 1 |
| Logout only navigated | Critical | `lib/widgets/panel_layout.dart`, admin/teacher/student dashboards | Logout handlers pushed `RoleSelectionScreen` without calling Firebase Auth. | Confirmed; handlers now call `AuthRepository.signOut()`. | Sessions could remain active after “logout.” | Reused authenticated sessions. | Phase 1 |
| Firestore rules are public | Critical | `firestore.rules` | Every legacy collection used `allow read, write: if true`. | Confirmed; replaced with a draft default-deny policy. | Backend access was not restricted. | Public reads/writes and data destruction. | Phase 1 |
| Two attendance schemas | Critical | `lib/screens/student/student_dashboard.dart`, `lib/screens/student/student_attendance_screen.dart`, `lib/services/attendance_service.dart`, `lib/services/attendance_firestore_service.dart` | Student screens query top-level `attendance/{doc}.studentAttendance`; newer services write nested branch/semester/subject/lecture attendance. | Confirmed; intentionally not migrated. | Attendance can appear missing or zero. | Unsafe rule design and inconsistent records. | Phase 2 |
| Model/Firestore field mismatches | High | `lib/models/student_model.dart`, timetable/subject/announcement/attendance models and services | Source uses conflicting names/types such as `rollNo`/`rollNumber`, `period`/`periodNumber`, and string/Timestamp dates. | Confirmed; not changed in Phase 1. | Empty fields, failed filters, wrong analytics. | Silent data corruption. | Phase 2 |
| Dynamic access to nonexistent attendance field | High | `lib/screens/teacher/teacher_students_screen.dart` | Audit finding matches the source’s dynamic attendance access. | Confirmed; not changed. | Teacher student view can fail at runtime or show placeholders. | Schema errors hidden from compiler. | Phase 4/5 |
| Duplicate attendance services | High | `lib/services/attendance_service.dart`, `lib/services/attendance_firestore_service.dart` | Both contain attendance writers with different paths/representations. | Confirmed; not deleted to preserve current work. | Different screens can disagree. | Future writes can split data further. | Phase 2/3 |
| Placeholder/hardcoded attendance UI | High | `lib/screens/teacher/teacher_dashboard.dart`, `lib/screens/teacher/teacher_attendence_history_screen.dart` | Dashboard uses `Future.value(0)` and history contains a refactoring placeholder. | Confirmed; not changed. | Users see incomplete history/counts. | Misleading operational data. | Phase 4/5 |
| Direct Firestore calls from widgets | High | Admin/student/teacher screens | `rg` found direct `FirebaseFirestore.instance` calls in screens in addition to services. | Confirmed; not changed. | Errors and authorization behavior vary by screen. | Repository boundaries and testing are weak. | Phase 3/5 |
| Stream listeners not retained/cancelled | High | Multiple admin and student screens | Source uses `.listen(...)` without consistently retaining subscriptions for `dispose()`. | Confirmed; not changed. | Rebuilds can keep stale listeners running. | Resource leaks and duplicate updates. | Phase 5 |
| Hardcoded institution/branch data | Medium | `lib/utils/college_config.dart`, announcement screens and dashboards | Static branch/semester/period data appears in several files. | Confirmed; not changed. | Different screens can show different choices. | Wrong targeting and timetable data. | Phase 2/5 |
| Stale analyzer report | Medium | `analyze_output.txt` | The committed report is a generated snapshot and cannot establish the current result. | Confirmed; not deleted in this batch to avoid removing user history. | Maintainers may trust stale diagnostics. | Missed regressions. | Phase 0/6 |
| Generic platform/release configuration | Medium | Android/web/iOS/macOS/Linux/Windows files | Package/application metadata remains generic; `firebase_options.dart` configures only Android/web. | Confirmed; not changed. | Non-Android/web launches are unsupported or generic. | Release signing/configuration risk. | Phase 6 |
| Minimal automated test coverage | High | `test/widget_test.dart` | The old test was Flutter’s counter test and did not exercise this app. | Confirmed; replaced with auth-focused tests; 8 emulator rule tests now pass locally. | Security regressions were easy to miss. | No confidence in auth/rules. | Phase 1/6 |
| Firebase Auth dependency unused by old UI | Critical | `pubspec.yaml`, old `lib/screens/login_screen.dart` | Dependency existed, but old screen never imported or called Firebase Auth. | Confirmed; Phase 1 now owns Auth calls in a repository. | No session restoration. | Identity was client-trusted. | Phase 1 |

## Additional verification notes

- `lib/firebase_options.dart` contains generated client configuration for the
  configured Android/web Firebase app. It contains no service-account private
  key; no credentials were printed or added.
- The legacy teacher/student documents do not consistently contain UID links.
  Phase 1 therefore authenticates through `users/{uid}` and intentionally does
  not claim that legacy profile ownership is complete.
- The new rule file denies both attendance shapes. This is deliberate until a
  canonical schema and teacher assignment model exist.
