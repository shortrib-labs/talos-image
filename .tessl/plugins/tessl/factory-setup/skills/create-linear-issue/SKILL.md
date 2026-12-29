---
name: create-linear-issue
description: Draft and file Linear issues that the Tessl factory turns into pull requests, delegated to Tessl with the person's own Linear access. Use to hand work to Tessl through Linear, break a task into issues built in order, or learn how to write one.
---

# Create a Linear issue for the factory

Write issues the factory can build without asking, and file them in Linear as
the person. [Writing a ticket for the factory](../factory-setup/references/writing-factory-tickets.md)
says how to find the state and delegate the factory starts on, what an issue
says, and how to size and order a batch. Read it first.

## Steps

1. Check [Regional setup](../factory-setup/references/region.md) and keep
   every `tessl` command in that region. Find how this project takes tickets,
   as that doc says, in either region. When its Loop starts on a GitHub
   label, use [create-github-issue](../create-github-issue/SKILL.md) instead.
2. Find Linear access: a Linear MCP server, or the Linear API with the
   person's own key in `LINEAR_API_KEY`. With neither, ask the person to
   connect a Linear MCP server or set a key, and wait.
3. Find the team. `tessl api /v1/orgs/<org id>/integrations/linear/routes`
   lists which Linear team runs in which project: take the team whose
   `projectId` is this project. A `linearTeamId` of `*` routes every team
   without a route of its own. When more than one team fits, ask which.
4. Find Tessl in Linear: the app user the Loop starts on. Read the Loop's
   trigger `when` for `event.data.delegateId`. When it is
   `{{ linear.tesslApp.userId }}`, as in the standard starter, Tessl
   substitutes the selected region's installation: take its
   `connectionData.agentAppUserId` from
   `tessl integrations view linear --workspace <workspace> --json`, run with
   that region's `--region` flag. Otherwise take the literal id. Delegate to
   the workspace's app user with that id; a workspace can hold both Tessl and
   Tessl EU, and the delegate must be the one for the selected region's
   installation. When the trigger names no id, or no user matches, or both
   apps could fit, stop and ask the person which to use. Never hard-code a
   workspace or user id.
5. Draft each issue from the repository, as the doc says.
6. Show the drafts and wait for the person's yes.
7. File each one in the team, assigned to the person. The **start state** is
   the team's state the trigger's `when` selects: the state of that name when
   it names one, or a state of that type when it names a type, using the
   team's first of that type by `position`. Hand it over as the trigger's `on`
   allows, as the doc says.
   - **No blockers:** create it in the start state with Tessl as delegate,
     when the trigger starts on create.
   - **With blockers, or a trigger only on update:** create it in Backlog
     without a delegate, add any `blocked by` relations, then make one update
     that sets Tessl as delegate and moves it to the start state. A trigger
     only on create never starts on that update: say so and ask.
   - **To park it until the person decides:** leave it in Backlog. Delegating
     it and moving it to the start state later starts the work when the
     trigger starts on update.
8. Give each issue's link, and say how to stop the work: move the issue to
   Backlog with Tessl still its delegate. When the project's follow ticket
   changes Loop is active, that cancels a run in progress; otherwise the run
   stops at its next check of the issue and uses credits until then.
   Removing Tessl as delegate only stops new runs.

## Rules

- The Loop starts on every event in its trigger's `on` that leaves the issue
  delegated and in the start state, an unstarted status (usually Todo) in the
  starter. A delegated issue in Backlog or Triage is parked: the Loop does
  not start on it until it moves to the start state. Being in that
  state makes the issue eligible, not certain to start: an unanswered Tessl
  question or an open blocker still holds it. Do not edit an issue in that
  state; once it has a pull request, comment on the pull request.
- Never delegate an issue the person did not ask to hand over.
- Never print the API key or put it in a command line argument.
- When a call is refused, do not work around it: ask the person to make the
  change in Linear.
