# Future data migration plan

This document is a design only. It contains no executable migration, performs
no Firebase reads or writes, and must not be used against a production project
without a later approved implementation and release plan.

## Sources and targets

| Source | Target | Key mapping |
| --- | --- | --- |
| `users/{uid}` | `users/{uid}` | Validate Phase 1 profile; quarantine invalid role, IDs, activity flag, or timestamps |
| `students/{id}` | `students/{studentId}` | Preserve stable ID where safe; map `rollNo` to `rollNumber`, normalize roll, convert semester to integer, map branch to `branchId` only when unambiguous |
| `teachers/{id}` | `teachers/{teacherId}` | Preserve document ID; map embedded `id` to document identity, classify `subjects` values, and require explicit UID linking |
| `branches/{id}` | `branches/{branchId}` | Preserve document ID; map `branchName`/`branchCode` to name/code and compute normalized code |
| `subjects/{id}` | `subjects/{subjectId}` | Preserve ID where safe; map subject code/name, branch, integer semester, teacher ID, and compute uniqueness key |
| `timetable/{id}` | `timetableSlots/{slotId}` | Map day to weekday, `period`/`periodNumber` to period number, stable IDs to subject/teacher references, and compute conflict key |
| `announcements/{id}` | `announcements/{announcementId}` | Map sender identity, message to body, audience fields to typed audience and target lists, and retain timestamps |
| `attendance/{lectureId}` | `attendanceSessions/{sessionId}` plus entries | Expand `studentAttendance[]`; recover session context or quarantine if date/period/subject/branch is ambiguous |
| nested `.../lectures/{lectureId}/attendance/{studentId}` | `attendanceSessions/{sessionId}/entries/{studentId}` | Recover parent path context, map boolean to status only when policy permits, and quarantine missing session metadata |

## Conversion rules

- Read aliases only in a compatibility parser; canonical output uses one field
  name per value.
- Convert integer-like semester strings only when they contain a complete
  base-10 integer in the supported range. Do not convert arbitrary text.
- Convert ISO timestamps only for fields and collections where source evidence
  confirms the legacy string format. Invalid or missing required dates go to
  quarantine.
- Map `isPresent: true` to `present` and `false` to `absent` only when no
  richer status or correction information exists. Never infer `late` or
  `excused`.
- Preserve source document IDs in a source-to-target mapping report.
- Never copy display names into ID fields or invent UID relationships.

## Attendance-array expansion

For each legacy lecture document, first validate the parent context. For each
array item, validate student identity and boolean status, then emit one planned
entry under a planned session. Duplicate student IDs, malformed items, missing
parent context, and conflicting duplicate lecture records are quarantined with
the source path and reason.

## Safety and operational design

Any future implementation must provide:

- a read-only dry-run mode as the default;
- explicit source/target project IDs and a refusal to use production by default;
- an approval token or equivalent future release gate before writes;
- source export/backup and immutable input snapshot;
- idempotency keys and resumable checkpoints;
- per-collection source/accepted/rejected/duplicate counts;
- checksums for normalized records and a source-to-target mapping report;
- bounded batches below Firestore limits with retry handling;
- invalid-record quarantine that is reviewable but never silently dropped;
- emulator tests for parsers, mapping, duplicate handling, and rule behavior;
- post-write validation of counts, references, timestamps, and status values;
- a rollback plan based on target IDs and a retained source backup.

No migration utility is created in Phase 2. A later tool, if approved, must
contain no credentials and must perform no work at import or startup time.

## Approval gates

1. Owner approves the canonical schema and source inventory.
2. A dry run against an exported fixture produces accepted/rejected counts and
   sample mappings.
3. Emulator migration tests and rollback tests pass.
4. A staging Firebase project is validated separately from production.
5. Production backup, maintenance window, and rollback owner are confirmed.
6. A later explicit approval authorizes a production write.

Phase 2 stops before all of these gates.
