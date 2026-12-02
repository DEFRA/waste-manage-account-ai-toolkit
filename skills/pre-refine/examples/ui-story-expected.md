# Expected output for ui-story.md

The output "pre-refine the example `ui-story.md`" should give. The verdict and each item must
match; the wording may differ.

## [ABC-102](https://example.atlassian.net/browse/ABC-102): Change the contact email of an organisation (Ready for refinement, screen)
**Verdict:** Not ready: the design is a screenshot that is still changing, and the empty-field
and failed-save states are not written.

**Can a tester mark each scenario pass or fail?**
- 1: Yes
- 2: Yes

**Needed before refinement**
- [ ] "Design: see the attached screenshot `contact-email-page.png`", and UCD's comment says "The
  design file is still changing" → link the signed-off frame of the "Contact email" page.
  *(moving requirement or design; [ABC-102 Comments](https://example.atlassian.net/browse/ABC-102))*
- [ ] No scenario covers an empty "Contact email" field or a save that fails → decide the message
  and the page the admin sees in each. *(missing states)*

**Worth considering**
- [ ] The story has no accessibility, performance or security line, and it changes a screen →
  add one line on each, or "not applicable". *(no accessibility, performance or security line)*
- [ ] Scenario 2 states only the message "next to the "Contact email" field" → add the error
  summary above the h1 that takes focus and links to the field, and the page title prefixed
  "Error: ". *([GDS: error summary](https://design-system.service.gov.uk/components/error-summary/))*

**Open questions**
- Which frame of the design file is the signed-off "Contact email" page? (UCD)
  [ABC-102 Comments](https://example.atlassian.net/browse/ABC-102)
- What message shows when the "Contact email" field is empty? (UCD)
  [ABC-102 Description](https://example.atlassian.net/browse/ABC-102)
- What does the admin see when the save fails, and does the page keep the email they entered?
  (PO) [ABC-102 Description](https://example.atlassian.net/browse/ABC-102)

**Proposed story** (a proposal: nothing here answers an open question)

**As an** organisation admin, **I want** to change my organisation's contact email, **so that**
notices from the service reach the right inbox.

### Context
The service is public-facing and runs on a GOV.UK domain, at
`https://example-returns.service.gov.uk`. An admin sees the contact email on the "Organisation details" page but cannot change it; they
phone the helpdesk. This story adds a "Contact email" page, reached from the "Change" link next to
the contact email. It saves through `PUT /organisations/{organisationId}/contact` (ABC-109), which
does not change.

The page has one field:

- "Contact email", required: an email address, at most 254 characters.

Test data: in the test environment, the user `admin.one@example.com` has the role
`organisation.admin` for the organisation "Example Ltd", whose contact email is
`old@example.com`.

Design: [GAP: which frame of the design file is signed off?]

Accessibility: [GAP: which WCAG 2.2 AA checks apply, or "not applicable"?]
Performance: [GAP: any target for the save, or "not applicable"?]
Security: [GAP: only `organisation.admin` can change the email, or "not applicable"?]

### Scenarios
1. Change the contact email
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new@example.com`
   **When** the admin selects "Save"
   **Then** the service shows the "Organisation details" page with the contact email
   `new@example.com`
2. Email in the wrong format: inline message
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new.example.com`
   **When** the admin selects "Save"
   **Then** the page shows the message "Enter an email address in the correct format, like
   name@example.com" next to the "Contact email" field
3. Email in the wrong format: error summary
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new.example.com`
   **When** the admin selects "Save"
   **Then** an error summary above the h1 takes focus, with a link to the "Contact email" field
   that reads "Enter an email address in the correct format, like name@example.com"
4. Email in the wrong format: page title
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has
   entered `new.example.com`
   **When** the admin selects "Save"
   **Then** the page title starts "Error: "
5. Empty email
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd" and has left
   "Contact email" empty
   **When** the admin selects "Save"
   **Then** the page shows the message [GAP: which message for an empty field?] next to the
   "Contact email" field
6. Save fails
   **Given** `admin.one@example.com` is on the "Contact email" page of "Example Ltd", has entered
   `new@example.com`, and the save fails
   **When** the admin selects "Save"
   **Then** the service shows [GAP: which page and message when the save fails, and is the entered
   email kept?]

### Out of scope
- Changing the organisation's name: ABC-112.

### Links
- Epic: ABC-110. Related: ABC-111. Endpoint: ABC-109.
- Design: [GAP: link to the signed-off frame]

### Open questions
- Which frame of the design file is the signed-off "Contact email" page? (UCD)
- What message shows when the "Contact email" field is empty? (UCD)
- What does the admin see when the save fails, and does the page keep the email they entered? (PO)

**Found on the way**
- Nothing.

**How this was read**
- Read from the example file `examples/ui-story.md`, not Jira; its key, site and service are made
  up.
- Story type: screen, from its page, field and message scenarios.
- Service context: on a GOV.UK domain and public-facing, from the story's Context. The standards
  in `references/standards.md` for any UI change were applied.
- No repositories were read.
