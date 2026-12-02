# ABC-101: Return the latest report for an organisation

A made-up story for trying the skill. Its key, site, people and data are invented.

| Field | Value |
|---|---|
| Key | ABC-101 |
| Site | https://example.atlassian.net |
| Type | Story |
| Status | Ready for refinement |
| Epic | ABC-100: Organisation reports API |
| Criteria written | 3 November 2026 |
| Links | Relates to ABC-099: List the reports of an organisation |
| Attachments | None |

## Description

**As a** client service, **I want** to fetch the latest report of an organisation, **so that** I
can show its current figures without listing every report.

### Context

Organisations submit one report per period. Clients list every report today with
`GET /organisations/{organisationId}/reports` (ABC-099) and pick one themselves. This story adds
an endpoint that returns the latest one. The endpoint is new, so no existing consumer changes.
Contract page: https://example.atlassian.net/wiki/spaces/ABC/pages/101/Reports+API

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

1. Get the latest report and download it
   **Given** organisation `0b6f3c1e-5a2d-4e8f-9c71-2d4a6b8e0f13` has reports for `2026-08` and
   `2026-09`
   **When** the client calls `GET /organisations/{organisationId}/reports/latest` and follows the
   `downloadUrl`
   **Then** the service returns 200 with the `2026-09` report, and the download returns the PDF
2. Report fields
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns 200 with a body that holds `reportId`, `period`, `submittedAt`,
   `status` and `downloadUrl`
3. No reports yet
   **Given** organisation `9d2e7a40-1c3b-4f65-8a09-5e7c1b3d2f88` has no reports
   **When** the client calls `GET /organisations/{organisationId}/reports/latest`
   **Then** the service returns 404 with the body `{ "code": "NO_REPORTS" }`

### Out of scope

- Listing every report of an organisation: ABC-099.

## Comments

None.
