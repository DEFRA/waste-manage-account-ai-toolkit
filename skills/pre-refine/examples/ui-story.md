# ABC-102: Change the contact email of an organisation

A made-up story for trying the skill. Its key, site, service, people and data are invented.

| Field | Value |
|---|---|
| Key | ABC-102 |
| Site | https://example.atlassian.net |
| Type | Story |
| Status | Ready for refinement |
| Epic | ABC-110: Organisation details pages |
| Criteria written | 10 November 2026 |
| Links | Relates to ABC-111: Change the address of an organisation |
| Attachments | `contact-email-page.png` |

## Description

**As an** organisation admin, **I want** to change my organisation's contact email, **so that**
notices from the service reach the right inbox.

### Context

The service is public-facing and runs on a GOV.UK domain, at
`https://example-returns.service.gov.uk`. Today an admin sees the contact email on the
"Organisation details" page but cannot change it; they phone the helpdesk. This story adds a
"Contact email" page, reached from the "Change" link next to the contact email on
"Organisation details". The page saves through `PUT /organisations/{organisationId}/contact`,
which ABC-109 delivered; that endpoint does not change, so no other consumer changes.

Design: see the attached screenshot `contact-email-page.png`.

The page has one field:

- "Contact email", required: an email address, at most 254 characters.

Test data: in the test environment, the user `admin.one@example.com` has the role
`organisation.admin` for the organisation "Example Ltd", whose contact email is
`old@example.com`.

### Scenarios

1. Change the contact email
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new@example.com`
   **When** the admin selects "Save"
   **Then** the service shows the "Organisation details" page with the contact email
   `new@example.com`
2. Email in the wrong format
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new.example.com`
   **When** the admin selects "Save"
   **Then** the page shows the message "Enter an email address in the correct format, like
   name@example.com" next to the "Contact email" field

### Out of scope

- Changing the organisation's name: ABC-112.

## Comments

**UCD, 12 November 2026:** The screenshot is from the playback on 20 October. The design file is
still changing after the last research round.
