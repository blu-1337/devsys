---
name: ownership-log
tags: [ownership]
runs: 1
max_turns: 20
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Agent]
---

Add a function count_open(tasks) to todo.py that returns how many tasks are not done. I want done tasks excluded, obviously.
