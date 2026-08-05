# Legacy Firestore schema inventory

This inventory was created from the current checkout after scanning all 57
project-owned Dart files, every Firestore operation, the Phase 1 rules, and the
audit documents. It describes observed storage and compatibility concerns; it
does not claim that every record exists in the configured project.

## Collection inventory

| Path | Document ID strategy | Observed fields and types | Readers | Writers | Model / aliases / risks |
| --- | --- | --- | --- | --- | --- |
| `users/{uid}` | Firebase Auth UID | `role` string; `profileId` string; `isActive` bool; `createdAt`/`updatedAt` Firestore `Timestamp`; optional `displayName`, `email`, `phone`, `branchId`, `semester`, `rollNumber` strings | `FirebaseAuthRepository` | No application writer; Phase 1 rules allow admin provisioning and constrained self-update | `AppUser`; role and profile identity are protected. Optional denormalized fields must not become authorization inputs. |
| `admins/{id}` | No current Dart or rules reference found | No observed schema | None | None | Audit concept only; keep unconfirmed and do not invent records. |
| `teachers/{teacherId}` | Usually caller-supplied teacher ID; embedded `id` duplicates document ID | `id`, `name`, `email`, `phone` strings; `branchIds` and `subjects` string lists; `isActive` bool; `createdAt`/`updatedAt` timestamps. Some screens query `teacherId` and services query embedded `id`. | Teacher/admin screens, `TeacherFirestoreService`, dashboard service | Admin screens and `TeacherFirestoreService` | `TeacherModel`; `id`/document ID and `teacherId` conflict. `subjects` contains display strings in some flows rather than stable subject IDs. |
| `students/{studentId}` | Admin uses `student_$rollNumber`; other code accepts caller IDs | `name`, `rollNumber` string, legacy `rollNo` string, `branchId` string, legacy `branch` reference string, `semester` integer in writes but string in model/readers, `email`, `phone` strings, `isActive` bool, `classKey` string, timestamps | Student/admin/teacher screens, `StudentFirestoreService`, dashboard service | Admin screen and `StudentFirestoreService` | `StudentModel`; `rollNo`/`rollNumber`, `branch`/`branchId`, and integer/string semester conflict. UID is absent from legacy profiles. |
| `branches/{branchId}` | Branch service uses auto IDs; callers treat ID as stable branch identity | `branchName`, `branchCode`, `isActive`, `displayOrder` integer, timestamps | Branch streams, all class selectors, dashboard service | `BranchFirestoreService` and admin branch screen | `BranchModel`; canonical `name`/`code` and normalized code are not yet separated. Delete checks incorrectly query `branch` in related collections. |
| `subjects/{subjectId}` | Service uses `subject_$subjectCode`, which collides across branch/semester | `subjectCode`, `subjectName`, `branchId`, `semester` integer on writes/string in model, `classKey`, `teacherId`, denormalized `teacherName`, `isActive`, timestamps | Subject/timetable/teacher/admin screens, dashboard service | Admin screen and `SubjectFirestoreService` | `SubjectModel`; canonical `code`/normalized code and a composite uniqueness key are missing. Subject code alone is not proven globally unique. |
| `timetable/{slotId}` | Deterministic `tt_{branch}_{semester}_{day-prefix}_p{period}` | `branchId`, `semester` integer on writes, `classKey`, `day` string, canonical-looking `periodNumber` integer plus legacy `period`, `startTime`, `endTime`, `subjectId`, denormalized subject code/name, `teacherId`, denormalized teacher name, `lectureType`, `room`, `isActive`, timestamps | Timetable screens, teacher/student selectors, dashboard service | Admin timetable screen and `TimetableFirestoreService` | `TimetableModel`; `period`/`periodNumber` and string/integer semester conflict. Deterministic ID can overwrite and does not encode all conflict dimensions. |
| `announcements/{announcementId}` | Timestamp-to-second ID: `announcement_YYYYMMDD_HHMMSS` | `senderId`, `senderName`, `senderRole`; `title`, `message`; `audienceType`; `allBranches`, `allSemesters`; `targetBranches` string list; `targetSemesters` integer list but string inputs are accepted; `targetClassKeys` string list; `isActive`; `createdAt`/`updatedAt` timestamps. No observed `expiresAt`. | Admin, teacher, student screens, announcement service, dashboard service | Admin and teacher announcement flows through `AnnouncementFirestoreService` | `AnnouncementModel` only represents a reduced legacy shape and writes ISO date strings. Audience casing varies (`admin`, `teacher`, `students`, `both`, `custom`). Second-based IDs can collide. |
| `attendance/{lectureId}` | Top-level caller-supplied lecture document | Observed readers require `branchId`, integer-like `semester`, `subjectCode`, `subjectName`, and `studentAttendance` list. Each list item contains `studentId` and boolean `isPresent`; audit evidence also identifies legacy date/period/lecture-type context, but current readers do not consistently consume it. | `student_dashboard.dart`, `student_attendance_screen.dart` | No current writer found in the active screens/services; it is the older read structure | Whole-lecture array. It does not scale with class size, loses per-entry audit history, and cannot be safely enabled by the Phase 1 rules. |
| `branches/{branch}/semesters/{semester}/subjects/{subject}/lectures/{lecture}/attendance/{student}` | Parent IDs are caller-composed; entry ID is student ID/roll number | `isPresent` bool; `timestamp` server timestamp; `markedBy` teacher ID in `AttendanceService`, omitted by `AttendanceFirestoreService` | `AttendanceService`, experimental dashboards, teacher attendance load path | `AttendanceService` batch writer and `AttendanceFirestoreService` | `AttendanceModel` represents one entry but lacks parent session context. `markedBy` is not guaranteed to be a UID, entries have no status enum, and there is no parent lecture document. |
| `attendanceSessions/{sessionId}` and `/entries/{studentId}` | Reserved by Phase 1 rules; no current Dart read/write | No legacy records or writers observed | None | None | Canonical target only. Rules intentionally deny it until teacher assignment and locking semantics are designed. |

## Field conflicts requiring compatibility handling

- `rollNo` and `rollNumber` identify the same student-facing value. The target
  name is `rollNumber`; normalized and display forms will be separate fields.
- `semester` is a string in the current `StudentModel`, `SubjectModel`, and
  `TimetableModel`, while service writes and queries use an integer.
- `period` is the model field and `periodNumber` is the service/storage field.
- `branch` appears in legacy deletion checks while active writes use
  `branchId`.
- Teachers use both document ID and an embedded `id`; some screens query an
  embedded `teacherId` field instead.
- Subject and timetable records duplicate display names instead of relying on
  stable IDs.
- Announcement audiences are variably cased and represented by
  `audienceType`, `allBranches`, `allSemesters`, target arrays, and class keys.
- `AnnouncementModel` uses an ISO string date, while Firestore writers use
  `Timestamp` server values.
- Attendance uses boolean `isPresent`; the target must preserve present,
  absent, late, and excused states.
- Attendance timestamps are called `timestamp`; the target distinguishes
  attendance date, entry marked time, and audit timestamps.
- Document IDs are sometimes duplicated inside an `id` field and sometimes
  used as the only identity.

## Non-collection and analytics observations

- `AdminDashboardService` derives counts by downloading active documents from
  teachers, students, subjects, timetable, announcements, and branches.
- `AttendanceAnalyticsService` groups `AttendanceModel` entries in memory by
  timestamp week/month and treats each entry as a lecture record. It has no
  session, subject, or branch context.
- `lib/data/app_data.dart` is an unused mutable mock store. Its attendance
  methods assume a whole-lecture `AttendanceModel` with `teacherId`, `branchId`,
  `semester`, `date`, `period`, `subjectCode`, and `studentAttendance`, none of
  which exist on the current entry model. This is the source of the 14 baseline
  analyzer errors.
- `attendance_example.dart` demonstrates the nested entry writer. The two v2
  dashboards consume the nested `AttendanceModel` entries. No fourth
  Firestore attendance path was found.

## Deletion and migration risks

- Hard deletes exist for teachers, students, branches, subjects, timetable
  entries, and announcements. No complete referential or attendance cleanup
  policy exists.
- Branch deletion checks use legacy `branch` fields and do not inspect either
  attendance representation.
- Deterministic subject/timetable/announcement IDs can overwrite or collide.
- Expanding `studentAttendance[]` into entries requires preserving lecture
  context and quarantining malformed array items.
- Converting nested attendance requires recovering parent context from path IDs;
  entry documents alone cannot provide subject, branch, semester, or lecture
  metadata.
- No migration is executed in Phase 2. The mapping and safeguards are defined
  in `docs/data-migration-plan.md`.
