# Story template

The shape the rewritten story takes and the checks aim at:

```markdown
**As a** <who>, **I want** <what>, **so that** <why>.

### Context
<What exists today, what triggered the story, links to the contract page, data model, design frame
and decision records it depends on.>

### Scenarios
1. <Name>
   **Given** <state>
   **When** <one action>
   **Then** <one observable outcome: for an API, the status and what comes back; for a screen, the
   exact text, destination and state>

### Out of scope
- <What is not in this story, and the story that owns it.>

### Links
- <Epic, related stories, contract page, data model, design frames, decision records.>

### Open questions
- <Question>? (<who answers: PO, UCD, Dev>)
```

- Each scenario holds one behaviour, with one observable outcome.
- A scenario that needs "and" in its When, or covers several outcomes, is split into one scenario
  per behaviour.
