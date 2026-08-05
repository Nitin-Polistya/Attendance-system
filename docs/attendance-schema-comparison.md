# Attendance schema comparison

Phase 2 does not migrate or enable attendance access. This comparison freezes
the evidence needed for a later migration.

## Structure A: legacy top-level lecture documents

Path:

```text
attendance/{lectureId}
```

Observed shape:

```text
branchId: String
semester: int-like value
subjectCode: String
subjectName: String
studentAttendance: List<Map>
  studentId: String
  isPresent: bool
```

The audit also identifies date, period, and lecture-type context in this older
shape, but the current readers do not consistently require or parse those
fields. `student_dashboard.dart` and `student_attendance_screen.dart` stream
this collection and filter the embedded array by roll number. No active writer
in the current checkout writes this structure.

Consequences:

- One document grows with class size and can approach Firestore document and
  write limits.
- A single correction rewrites the lecture array.
- Entry-level marked time, marker UID, correction reason, and status history
  are not retained.
- Student and teacher history depends on client-side array filtering.
- Phase 1 rules deny this path, so it is not currently readable or writable.

## Structure B: nested attendance entry documents

Paths written by both attendance services:

```text
branches/{branchId}/semesters/{semesterId}/subjects/{subjectId}/lectures/{lectureId}/attendance/{studentId}
```

The parent documents are implicit path containers; no session metadata document
is written. Entry shapes are:

```text
isPresent: bool
timestamp: Timestamp server value
markedBy: String              # AttendanceService only
```

`AttendanceFirestoreService` omits `markedBy`. `AttendanceService` writes a
batch for a map of student IDs and can query with collection-group reads. The
teacher attendance screen loads and writes this structure. The v2 dashboards
and `AttendanceAnalyticsService` consume the entries as if they were complete
attendance records, even though parent context is not present in the model.

Consequences:

- Per-student documents scale better than one lecture array, but batch writes
  are not chunked and can exceed Firestore limits for large classes.
- Parent IDs contain context, but there is no canonical attendance date,
  status, submit/lock state, or immutable audit metadata.
- `markedBy` is a caller-provided teacher identifier rather than a verified UID.
- Collection-group queries need indexes and lose branch/semester/subject/
  lecture context unless it is materialized or reconstructed from the path.
- The Phase 1 rules explicitly deny this legacy nested path.

## Structure C: in-memory/mock and analytics representation

`AttendanceModel` represents one entry with `studentId`, `isPresent`,
`timestamp`, and `markedBy`. `AttendanceAnalyticsService` treats a list of
these entries as a complete history. `AppData.attendanceRecords` instead
expects the same type to contain whole-lecture fields such as `teacherId`,
`branchId`, `date`, `period`, `subjectCode`, and `studentAttendance`; those
members do not exist and cause the 14 baseline analyzer errors.

This is not a third Firestore collection, but it is a third incompatible domain
assumption that must not be preserved as a dynamic map.

## Canonical recommendation

Use a session document plus entry subcollection:

```text
attendanceSessions/{sessionId}
attendanceSessions/{sessionId}/entries/{studentId}
```

The session owns branch, semester, subject, teacher, timetable slot, date,
period, lecture type, status, and audit timestamps. Each entry owns the
student, a typed status (`present`, `absent`, `late`, or `excused`), marker,
time, and optional correction metadata. The recommended fields and deterministic
identifiers are defined in `docs/canonical-firestore-schema.md`.

The session design retains context, supports locking and audit rules, avoids
large arrays, and permits indexed student history. A later migration must
quarantine malformed or ambiguous records rather than guessing.

## Migration implications

| Concern | Structure A | Structure B | Canonical handling |
| --- | --- | --- | --- |
| Source context | Embedded or inconsistently named | Encoded only in parent path | Explicit session fields |
| Student identity | Roll number in array | Student/roll document ID | Canonical student document ID |
| Status | Boolean only | Boolean only | Typed status enum |
| Audit | Usually absent | Caller-provided `markedBy` and timestamp | Verified UID and immutable audit fields |
| History query | Full lecture documents and client filtering | Collection group with path reconstruction | Indexed sessions/entries and scoped queries |
| Batch risk | Whole-array rewrites and document size | Unchunked per-class batch | Chunked, idempotent migration writes |
| Security | Broad document access would expose all students | Parent assignment is difficult to validate | Rules validate session assignment and lock state |
| Information loss | Date/period may be missing or ambiguous | Parent metadata is absent | Quarantine when required context cannot be recovered |
