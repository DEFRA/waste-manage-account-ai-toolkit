# Expected output for ready-story.md

The output "pre-refine the example `ready-story.md`" should give. The verdict and each item must
match; the wording may differ.

## [ABC-103](https://example.atlassian.net/browse/ABC-103): Add a contact to an organisation (Ready for refinement, API)
**Verdict:** Ready: every scenario can be marked pass or fail, and nothing is needed before
refinement.

**Can a tester mark each scenario pass or fail?**
- 1: Yes
- 2: Yes
- 3: Yes
- 4: Yes
- 5: Yes
- 6: Yes
- 7: Yes
- 8: Yes
- 9: Yes

**Needed before refinement**
- None.

**Worth considering**
- [ ] "Changing or removing a contact" is out of scope, but no story owns it → name the story
  that does, or say it is not planned. *(unclear scope edge;
  [ABC-103 Out of scope](https://example.atlassian.net/browse/ABC-103))*

**Open questions**
- Which story owns changing or removing a contact, or is it not planned? (PO)
  [ABC-103 Out of scope](https://example.atlassian.net/browse/ABC-103)

**Proposed story** (a proposal: nothing here answers an open question)

**As a** client service, **I want** to add a contact to an organisation, **so that** the
organisation's notices reach the right person without a call to the helpdesk.

### Context
Clients list the contacts of an organisation with `GET /organisations/{organisationId}/contacts`
(ABC-121), but only the helpdesk can add one. This story adds
`POST /organisations/{organisationId}/contacts`, a new endpoint that writes to the existing
contacts table without a column change, so no existing consumer changes and no migration,
configuration change or feature flag is needed.

Request:

- `organisationId`, path, required: a UUID.
- `name`, body, required: a string of 1 to 100 characters.
- `email`, body, required: an email address of at most 254 characters. Two emails that differ
  only in letter case are the same email.
- `phone`, body, optional: a UK number in E.164 format, `+44` followed by 10 digits.

Response body fields on 201:

- `contactId`: a UUID.
- `name`, `email`: as sent.
- `phone`: as sent; absent when not sent.
- `createdAt`: an ISO 8601 date-time in UTC.

Error response body: `{ "code": "<code>" }`, with the code each scenario names.

Test data: in the test environment, organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47` has one
contact, `sam@example.com`. A client with the role `contacts.write` calls the endpoint unless a
scenario says otherwise.

### Scenarios
1. Add a contact
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47` has no contact with the email
   `jo@example.com`
   **When** the client posts `{ "name": "Jo Bloggs", "email": "jo@example.com" }`
   **Then** the service returns 201 with a body that holds a new `contactId`, the `name` and
   `email` sent, and `createdAt`
2. Unknown organisation
   **Given** no organisation has the id `00000000-0000-4000-8000-000000000000`
   **When** the client posts `{ "name": "Jo Bloggs", "email": "jo@example.com" }` to that
   organisation
   **Then** the service returns 404 with the body `{ "code": "ORGANISATION_NOT_FOUND" }`
3. Organisation id not a UUID
   **Given** the id `not-a-uuid`
   **When** the client posts `{ "name": "Jo Bloggs", "email": "jo@example.com" }` to
   `/organisations/not-a-uuid/contacts`
   **Then** the service returns 400 with the body `{ "code": "INVALID_ORGANISATION_ID" }`
4. Email in the wrong format
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47`
   **When** the client posts `{ "name": "Jo Bloggs", "email": "jo.example.com" }`
   **Then** the service returns 400 with the body `{ "code": "INVALID_EMAIL" }`
5. Name missing
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47`
   **When** the client posts `{ "email": "jo@example.com" }`
   **Then** the service returns 400 with the body `{ "code": "NAME_REQUIRED" }`
6. Client not authorised
   **Given** a client without the role `contacts.write`
   **When** the client posts `{ "name": "Jo Bloggs", "email": "jo@example.com" }` to organisation
   `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47`
   **Then** the service returns 403 with the body `{ "code": "FORBIDDEN" }`
7. Duplicate email
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47` has the contact `sam@example.com`
   **When** the client posts `{ "name": "Sam Jones", "email": "SAM@example.com" }`
   **Then** the service returns 409 with the body `{ "code": "DUPLICATE_EMAIL" }`
8. Add a contact with a phone
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47` has no contact with the email
   `alex@example.com`
   **When** the client posts
   `{ "name": "Alex Smith", "email": "alex@example.com", "phone": "+441632960123" }`
   **Then** the service returns 201 with a body that holds a new `contactId`, the `name`, `email`
   and `phone` sent, and `createdAt`
9. Phone not in E.164 format
   **Given** organisation `4c8e2f6a-3b1d-4a7e-9f02-6d5b8c1e3a47`
   **When** the client posts
   `{ "name": "Jo Bloggs", "email": "jo@example.com", "phone": "01632 960123" }`
   **Then** the service returns 400 with the body `{ "code": "INVALID_PHONE" }`

### Out of scope
- Changing or removing a contact: [GAP: which story owns it, or is it not planned?]

### Links
- Epic: ABC-120. Related: ABC-121.
- Contract page: https://example.atlassian.net/wiki/spaces/ABC/pages/120/Contacts+API

### Open questions
- Which story owns changing or removing a contact, or is it not planned? (PO)

**Found on the way**
- Nothing.

**How this was read**
- Read from the example file `examples/ready-story.md`, not Jira; its key and site are made up.
- Story type: API, from its endpoint and response scenarios. No screen, so no service context and
  no standards were applied.
- No repositories were read.
