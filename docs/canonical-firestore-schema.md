# Canonical Firestore schema

This is the Phase 2 target only. No canonical attendance access is enabled in
`firestore.rules`, and no data is migrated by this change.

## Conventions

- Firestore document IDs are the authoritative identity; models do not write a
  duplicate `id` field.
- Stored timestamps are Firestore `Timestamp` values. Domain models expose
  typed date values and serializers convert them at the boundary.
- IDs are opaque strings. Display names are not substitutes for IDs.
- Integers are stored as Firestore integers, not numeric strings.
- Canonical writers use only the fields below. Legacy aliases are read only by
  explicitly named compatibility parsers.
- `isActive` is required and never defaults to `true` when parsing a malformed
  record.

## User profile: `users/{uid}`

Required fields: `role` (`admin`, `teacher`, `student`), `profileId`,
`isActive`, `createdAt`, and `updatedAt`. Optional display/contact fields may
be retained for compatibility, but role and authorization come only from this
UID-owned profile and the Phase 1 rules.

## Student: `students/{studentId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `uid` | string | Firebase Auth UID; required for an authenticated canonical profile, nullable only in compatibility reads |
| `name` | string | Display name |
| `rollNumber` | string | Display roll number |
| `rollNumberNormalized` | string | Trimmed/case-normalized lookup value; uniqueness key with institution policy |
| `email` | string, optional | Contact email |
| `phone` | string, optional | Contact phone if retained |
| `branchId` | string | Stable branch document ID |
| `semester` | integer | Academic semester |
| `isActive` | bool | Whether the profile is active |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |

Student document IDs are stable student IDs. `rollNo`, `branch`, and string
semester are legacy read aliases only.

## Teacher: `teachers/{teacherId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `uid` | string | Firebase Auth UID; nullable only for legacy compatibility reads |
| `teacherCode` | string | Human-facing institution code |
| `name` | string | Display name |
| `email` / `phone` | string, optional | Contact values |
| `branchIds` | list<string> | Assigned branch IDs |
| `subjectIds` | list<string> | Assigned subject IDs |
| `isActive` | bool | Whether the profile is active |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |

The document ID is authoritative. Embedded `id`, `teacherId`, and display
strings in `subjects` are compatibility aliases and are not canonical writes.

## Branch: `branches/{branchId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `code` | string | Display branch code |
| `codeNormalized` | string | Trimmed uppercase uniqueness value |
| `name` | string | Display branch name |
| `isActive` | bool | Whether the branch may be selected |
| `displayOrder` | integer | Existing UI ordering value; required for deterministic ordering |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |

Branch code alone is not used as the document ID because existing records use
auto IDs. A future uniqueness key must be normalized and transactionally
enforced.

## Subject: `subjects/{subjectId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `code` | string | Display subject code |
| `codeNormalized` | string | Normalized code |
| `name` | string | Display subject name |
| `branchId` | string | Owning branch |
| `semester` | integer | Owning semester |
| `teacherId` | string, optional | Current assigned teacher |
| `isActive` | bool | Whether the subject is active |
| `uniquenessKey` | string | Normalized branch/semester/code identity |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |

Subject code is not assumed globally unique. The uniqueness key must include
at least branch, semester, and normalized code; the exact institution policy
can later add course version or academic year.

## Timetable slot: `timetableSlots/{slotId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `branchId` | string | Class branch |
| `semester` | integer | Class semester |
| `weekday` | string | Normalized weekday value |
| `periodNumber` | integer | Period number |
| `subjectId` | string | Stable subject ID |
| `teacherId` | string | Stable teacher ID |
| `isActive` | bool | Whether the slot is active |
| `conflictKey` | string | Deterministic normalized class/day/period identity |
| `lectureType` / `room` | string, optional | Existing display/context values |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |

The conflict key must be deterministic and checked transactionally. Subject
and teacher display names are not canonical fields; old denormalized values may
be retained only in a later compatibility projection.

## Attendance session: `attendanceSessions/{sessionId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `branchId` | string | Class branch |
| `semester` | integer | Class semester |
| `subjectId` | string | Subject taught |
| `teacherId` | string | Assigned teacher profile ID |
| `timetableSlotId` | string | Source timetable slot |
| `attendanceDate` | Timestamp | Date represented by the session |
| `periodNumber` | integer | Period represented by the session |
| `lectureType` | string, optional | Lecture/lab/tutorial classification |
| `status` | string enum | `draft`, `submitted`, or `locked` |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |
| `submittedAt` | Timestamp, optional | Submission time |
| `submittedByUid` | string, optional | Auth UID that submitted |

`sessionId` should be deterministic from slot/date/period only where that
identity is proven unique; otherwise an auto ID plus a separate idempotency key
must be used.

## Attendance entry: `attendanceSessions/{sessionId}/entries/{studentId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `studentId` | string | Stable student document ID |
| `status` | string enum | `present`, `absent`, `late`, or `excused` |
| `markedAt` | Timestamp | Time the entry was marked |
| `markedByUid` | string | Auth UID that marked it |
| `correctionReason` | string, optional | Required by future correction policy when applicable |
| `originalStatus` | string enum, optional | Prior status for an audited correction |

The document ID is the student ID. A boolean `isPresent` is not canonical; a
consumer can derive present/absent metrics from the status enum.

## Announcement: `announcements/{announcementId}`

| Field | Type | Meaning |
| --- | --- | --- |
| `senderUid` | string | Auth UID of sender |
| `senderRole` | string enum | `admin` or `teacher` |
| `title` | string | Short title |
| `body` | string | Announcement content |
| `audience` | string enum | Typed audience representation |
| `branchIds` | list<string> | Target branches; empty means all only under an explicit policy |
| `semesters` | list<integer> | Target semesters |
| `isActive` | bool | Whether it is visible |
| `createdAt` / `updatedAt` | Timestamp | Lifecycle timestamps |
| `expiresAt` | Timestamp, optional | Visibility expiry |

The audience enum supports `students`, `teachers`, and `both`; legacy `custom`
and casing variants are compatibility inputs only. Sender display names are
resolved from profiles or treated as a non-authoritative denormalization.

## Statistics

No canonical statistics collection is introduced in Phase 2. `AttendanceStats`,
`ChartData`, and `DashboardStatsModel` remain computed DTOs. If persisted
aggregates are later needed, their source, freshness, and rebuild strategy
must be documented separately from attendance source-of-truth records.
