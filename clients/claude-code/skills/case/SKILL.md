---
name: case
description: Open one Correl8 case and its evidence - details, findings, IOCs, comments and runs. Use when the analyst names a case id or asks to look at a case.
argument-hint: <case id>
---

# Case

Give the analyst one case, `$ARGUMENTS`, and its evidence as a brief.

Correl8's kernel does the work. This session starts it, steers it and reads it: it does not reason through a workflow itself, and it never acts on Correl8 except through the `correl8` MCP tools.

Read it with `get_case`, `get_case_iocs` and `get_case_comments`; `get_case_tasks` and `list_runs` with the case id when tasks or past runs bear on it. Lead with what the case is about, its status and severity, then the findings, IOCs and the latest comments. Cite ids as Correl8 returns them; do not invent evidence the tools did not return. If no case id was given, ask for one or offer `/correl8:queue`.

Changing the case (comments, IOCs, status, closing) goes through the case write tools only when the analyst asks for that change; each is recorded on the trail under the credential's person.
