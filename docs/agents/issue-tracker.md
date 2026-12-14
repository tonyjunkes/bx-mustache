# GitHub Issues

Use `gh` from this clone for issues and specs. Before the first issue
creation in a session, verify `gh repo view --json nameWithOwner` returns
`tonyjunkes/bx-mustache`. If it differs, confirm the target with the user.

**PRs as a request surface: no.**

## Common operations

- Publish with `gh issue create --title "..." --body "..."`.
  Use `--body-file -` for multiline input from stdin.
- Fetch with `gh issue view <n> --json number,title,body,labels,comments`.
- List with `gh issue list --state open`. Filter with `--label` as needed.
- Change labels with `gh issue edit <n> --add-label "..."` or `--remove-label "..."`.
- Explain the resolution with `gh issue comment <n> --body "..."` before
  running `gh issue close <n>`.

## Relationships

Use `gh issue create --parent <parent>` or
`gh issue edit <parent> --add-sub-issue <child>` to link tickets.
Record blockers with `gh issue edit <child> --add-blocked-by <blocker>`.
A ticket is unblocked when all its blockers are closed.

If native relationships are unavailable, add `Part of #<parent>` and
`Blocked by: #<n>` as applicable at the top of the child body.
List children in the parent's task list.

## Wayfinder

Use one `wayfinder:map` issue for notes, decisions, and open questions.
Label children `wayfinder:research`, `wayfinder:prototype`,
`wayfinder:grilling`, or `wayfinder:task`. In map order, claim the first
open, unassigned child with no open blockers using
`gh issue edit <n> --add-assignee "@me"`. After resolving it, add a
summary and link under `## Decisions so far` in the map.
