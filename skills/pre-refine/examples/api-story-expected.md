# Expected output for api-story.md

The output "pre-refine the example `api-story.md`" should give. The verdict and each item must
match; the wording may differ.

## [ABC-101](https://example.atlassian.net/browse/ABC-101): Return the latest report for an organisation (Ready for refinement, API)
**Verdict:** Not ready: two scenarios cannot be marked pass or fail, the negative cases are
missing and "latest" is not defined.

**Can a tester mark each scenario pass or fail?**
- 1: No: "calls `GET /organisations/{organisationId}/reports/latest` and follows the
  `downloadUrl`" is two actions with two outcomes, so one can pass while the other fails.
- 2: No: it has no Given, so a tester cannot tell which organisation or reports to set up.
- 3: Yes

**Needed before refinement**
- [ ] Scenario 1 covers two behaviours: "and follows the `downloadUrl`" → split it into getting
  the latest report and downloading its PDF. *(untestable scenario)*
- [ ] Scenario 2 "Report fields" has no Given → state the organisation and the reports it has.
  *(untestable scenario)*
- [ ] No scenario covers an unknown `organisationId`, an `organisationId` that is not a UUID or a
  client without `reports.read` → decide the status and body of each. A duplicate does not apply
  to a read. *(missing negative cases)*
- [ ] "fetch the latest report" does not say latest by what: a `2026-08` report submitted after the
  `2026-09` one is latest by `submittedAt` but not by `period` → define "latest". *(vague words)*
- [ ] Scenario 1's "the download returns the PDF" gives no status → decide the status the download
  returns. *(outcome not stated)*

**Worth considering**
- None.

**Open questions**
- Is the latest report the one with the latest `period` or the latest `submittedAt`? (PO)
  [ABC-101 Description](https://example.atlassian.net/browse/ABC-101)
- What status and body does the service return for an unknown `organisationId`, an invalid
  `organisationId` and a client without `reports.read`? (Dev)
  [Contract page](https://example.atlassian.net/wiki/spaces/ABC/pages/101/Reports+API)
- What status does following the `downloadUrl` return with the PDF? (Dev)
  [ABC-101 Scenarios](https://example.atlassian.net/browse/ABC-101)

**Proposed story** (a proposal: nothing here answers an open question)

**As a** client service, **I want** to fetch the latest report of an organisation, **so that** I
can show its current figures without listing every report.

### Context
Clients list every report with `GET /organisations/{organisationId}/reports` (ABC-099) and pick one
themselves. This story adds `GET /organisations/{organisationId}/reports/latest`, a new endpoint,
so no existing consumer changes. "Latest" means [GAP: the latest `period` or the latest
`submittedAt`?].

Request:

- `organisationId`, path, required: a UUID.

Response body fields, all required:

- `reportId`: a UUID.
- `period`: the reporting period, `YYYY-MM`.
- `submittedAt`: an ISO 8601 date-time in UTC.
- `status`: `submitted` or `accepted`.
- `downloadUrl`: an absolute URL to the report as a PDF.

Test data: in the test environment, organisation `0b6f3c1e-5a2d-4e8f-9c71-2d4a6b8e0f13` has reports
for `2026-08` and `2026-09`, and organisation `9d2e7a40-1c3b-4f65-8a09-5e7c1b3d2f88` has none. A
client with the role `reports.read` calls the endpoint.

### Scenarios
1. Get the latest report
   **Given** organisation `0b6f3c1e-5a2d-4e8f-9c71-2d4a6b8e0f13` has reports for `2026-08` and
   `2026-09`
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns 200 with the [GAP: which report, once "latest" is defined?] report
2. Download the latest report
   **Given** the client holds the `downloadUrl` of the latest report of organisation
   `0b6f3c1e-5a2d-4e8f-9c71-2d4a6b8e0f13`
   **When** the client follows the `downloadUrl`
   **Then** the service returns [GAP: which status?] with the report as a PDF
3. Report fields
   **Given** organisation `0b6f3c1e-5a2d-4e8f-9c71-2d4a6b8e0f13` has reports for `2026-08` and
   `2026-09`
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns 200 with a body that holds `reportId`, `period`, `submittedAt`,
   `status` and `downloadUrl`
4. No reports yet
   **Given** organisation `9d2e7a40-1c3b-4f65-8a09-5e7c1b3d2f88` has no reports
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns 404 with the body `{ "code": "NO_REPORTS" }`
5. Unknown organisation
   **Given** no organisation has the id `00000000-0000-4000-8000-000000000000`
   **When** the client calls `GET /organisations/00000000-0000-4000-8000-000000000000/reports/latest`
   **Then** the service returns [GAP: which status and body for an unknown organisation?]
6. Invalid organisation id
   **Given** the id `not-a-uuid`
   **When** the client calls `GET /organisations/not-a-uuid/reports/latest`
   **Then** the service returns [GAP: which status and body for an id that is not a UUID?]
7. Client not authorised
   **Given** a client without the role `reports.read`
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns [GAP: which status and body for a client without `reports.read`?]

### Out of scope
- Listing every report of an organisation: ABC-099.

### Links
- Epic: ABC-100. Related: ABC-099.
- Contract page: https://example.atlassian.net/wiki/spaces/ABC/pages/101/Reports+API

### Open questions
- Is the latest report the one with the latest `period` or the latest `submittedAt`? (PO)
- What status and body does the service return for an unknown `organisationId`, an invalid
  `organisationId` and a client without `reports.read`? (Dev)
- What status does following the `downloadUrl` return with the PDF? (Dev)

**Found on the way**
- Nothing.

**How this was read**
- Read from the example file `examples/api-story.md`, not Jira; its key and site are made up.
- Story type: API, from its endpoint and response scenarios. No screen, so no service context and
  no standards were applied.
- No repositories were read.
