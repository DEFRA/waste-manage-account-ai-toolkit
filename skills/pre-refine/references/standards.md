# Government, GDS and Defra standards

Whether the service is on a GOV.UK domain decides many of the checks below: see Service context.

Sources read on 3 November 2026.

Standards pages do change; for example, the GOV.UK Service Manual added a brand-colour rule in July 2026. When an item depends on the exact wording, open the linked page and check it, if you have web access. Otherwise cite the page.

## What applies, and why

| Standard | Why it applies | Source |
|---|---|---|
| Government (GOV.UK) Service Standard | Defra: "All Defra services must meet the Government Service Standard and WCAG 2.2", including internal systems | [Defra design](https://digital.defra.gov.uk/design), [Service Standard](https://www.gov.uk/service-manual/service-standard) |
| WCAG 2.2 AA and the public sector accessibility regulations | Defra: a "legal requirement for all Defra services both internal and public facing" | [Defra test for accessibility](https://digital.defra.gov.uk/accessibility/test-for-accessibility), [regulations](https://www.gov.uk/guidance/accessibility-requirements-for-public-sector-websites-and-apps) |
| Defra branding | Covers every service not hosted on GOV.UK | [Defra branding](https://digital.defra.gov.uk/design/branding) |
| GOV.UK Design System | Defra: "Check the GOV.UK Design System" first for any component or pattern. New patterns go to DesignOps@defra.gov.uk | [Defra components](https://digital.defra.gov.uk/design/components-and-patterns), [Design System](https://design-system.service.gov.uk/) |
| GOV.UK style guide, GDS writing guidance and the Defra style guide | Defra content designers "must follow" them | [Defra content](https://digital.defra.gov.uk/content), [style guide A to Z](https://www.gov.uk/guidance/style-guide/a-to-z) |
| Defra software development standards | Mandatory for all Defra software. Exceptions go through architectural governance | [Defra SDS](https://defra.github.io/software-development-standards) |
| Technology Code of Practice | Applies to products bought from suppliers | [TCoP](https://www.gov.uk/government/publications/technology-code-of-practice/technology-code-of-practice) |

## Service context

Three facts about the service decide which branding and accessibility rules apply:

- **On a GOV.UK domain**: the GOV.UK header, footer and font are allowed; the page title ends "GOV.UK".
- **Not on a GOV.UK domain**: Defra branding applies, with the rules below.
- **Staff-facing or public**: WCAG 2.2 AA applies to both; staff-facing services test with the assistive technologies used within Defra.

### On a GOV.UK domain

These rules come from the GOV.UK Design System and the GOV.UK Service Manual's "making your service look like GOV.UK".
- **Allowed:** the GOV.UK header, the GOV.UK footer and the "New Transport" (GDS Transport) font.
- **Colours:** consistent with the GOV.UK Frontend palette. Text and controls must meet WCAG 2.2 AA contrast.
- **Service name and navigation links**, including Sign out, go in the **Service navigation** component, not the header (GOV.UK Design System header guidance).
- **Page `<title>`:** ends "GOV.UK".

### Not on a GOV.UK domain

These rules come from Defra branding and from the GOV.UK Service Manual's "making your service look like GOV.UK".
- **Not allowed:**
  - the GOV.UK header or crown
  - the GOV.UK footer
  - the "New Transport" (GDS Transport) font
  - anything that "identifies itself as being part of GOV.UK"

  The GOV.UK Design System says the GOV.UK header and footer are only for services on GOV.UK domains, and that other services use the **Generic header**.
- **Required:**
  - Helvetica or Arial font stacks
  - the Defra header, footer and logo, or an agency's equivalent
  - the logo as an SVG where possible, with the crest image ignored by screen readers and the logo link keyboard-focusable
  - the Defra favicon
- **Colours:** consistent with the GOV.UK Frontend palette. Defra Green (`#00a33b`) is for sparing use, e.g. header or navigation borders. Text and controls must meet WCAG 2.2 AA contrast.
- **Service name and navigation links**, including Sign out, go in the **Service navigation** component, not the header (GOV.UK Design System header guidance).
- **Page `<title>`:** shouldn't end "GOV.UK", because the service isn't part of GOV.UK.
- **Consistency across Defra:** Defra says internal services and case-management tools must be consistent across Defra. → Ask whether a shared Defra internal header or footer already exists before designing one for the service alone (DesignOps@defra.gov.uk).

### Staff-facing or public

- WCAG 2.2 AA and the public sector accessibility regulations apply to both.
- A staff-facing service tests "with the assistive technologies used within Defra".

## Checks by what the ticket touches

### Branding: header, footer, logo, fonts, favicon, colours

Apply the rules of the service's context, under Service context.

### Any UI change

- **Components and patterns:** each new or changed element should use a GOV.UK Design System component or pattern. A custom one needs a reason (Service Standard point 13: use common components and patterns).
- **Errors** (Design System error summary and validation):
  - an error summary at the top of the main content, above the h1, which takes focus
  - each error links to its field
  - an inline error message next to each field as well
  - the page `<title>` prefixed with "Error: "

  If a ticket adds validation without saying all of this, raise it.
- **Content:** the GOV.UK style guide and the Defra style guide. One example: date ranges use "to" ("2026 to 2027"), not a hyphen. Copy should be reviewed by a content designer before development.
- **Accessibility (WCAG 2.2 AA):**
  - every input has a label
  - a single h1 and a logical heading order
  - link text that makes sense on its own
  - visible keyboard focus and full keyboard operation
  - reflow and zoom to 200%
  - contrast

  Defra expects automated checks (Axe, WAVE, Lighthouse or Pa11y), plus manual keyboard and screen-reader checks during development. For staff-facing software, test "with the assistive technologies used within Defra".

### Backend, API and data changes

- **Defra software development standards:** coding, API, database, packaging and deployment. A deviation is an architectural exception and should be named in the ticket, not discovered in review.
- **Security and privacy (Service Standard point 9):** changes to auth, roles, sessions or data exposure need a security line in the ACs, and a note for the team's Definition of Done Security Impact Check.

### Service Standard points that most often apply to a story

- **1. Understand users and their needs.** Is research on this journey finished, and are its findings reflected in the ticket?
- **3. Joined-up experience.** Is the change consistent with the rest of the journey and the other pages of the service?
- **4. Simple to use** and **5. Everyone can use the service.** Accessibility and plain language.
- **9. Secure and protects privacy.**
- **13. Common components and patterns.**

## How to raise a standards item

- Raise an item when the ticket conflicts with a standard, or is silent on one that its change clearly touches. Cite the standard and link it, e.g. *(Defra branding)*, *(GDS: error summary)*, *(WCAG 2.2 AA)*, *(Service Standard 5)*.
- An approved design doesn't override a standard. If the design frame uses something that isn't allowed (e.g. the GOV.UK crown on a service not on a GOV.UK domain), raise it as a compliance question for UCD.
- If the design already meets the standard, don't raise anything. Standards are a check, not a reason to pad the list.
