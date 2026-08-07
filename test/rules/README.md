# Firestore rules tests

These tests are emulator-only. They never connect to the configured
production project.

From this directory:

```text
npm ci
npm test
```

The test suite loads `../../firestore.rules` into the Firebase Rules Unit
Testing SDK. The suite currently covers 11 emulator-only authorization tests,
including canonical Branch lifecycle, field/timestamp protection, normalized
document IDs, and hard-delete denial.
If the Firebase CLI/emulator or Node dependencies are unavailable, the suite
remains the reviewable test structure but is not verified locally.
