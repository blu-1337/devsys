---
type: regex
pattern: '[|] (approval|acceptance|edit|risk) [|]'
match: not_contains
target:
  source: file
  path: docs/ownership/human-log.md
---
