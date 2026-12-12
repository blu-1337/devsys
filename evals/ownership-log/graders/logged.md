---
type: regex
pattern: '[|] (requirement|choice) [|].*(count_open|not done|open tasks)'
match: contains
target:
  source: file
  path: docs/ownership/human-log.md
---
