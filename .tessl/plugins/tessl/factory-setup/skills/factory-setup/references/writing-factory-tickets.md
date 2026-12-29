# Writing a ticket for the factory

A ticket handed to the factory is the whole brief for an agent in Tessl's
cloud. Each run starts fresh and reads only the ticket, its comments, its
branch and its pull request. It cannot ask what was meant in a chat it never
saw.

## How this project takes tickets

1. Find this repository's Tessl project as
   [factory-setup](../SKILL.md#the-project) says, without
   creating one. No project means no factory: offer the factory-setup skill
   and stop.
   When the issue is for a repository the factory only works on, not its home,
   the project is the home's: ask for the home, and for a GitHub issue check
   that the repository is in `listensTo` in
   `tessl api /v1/projects/<project id>/repository-reach`. When it is not, the
   issue starts nothing: say so and ask where to file it.
2. Reading Loops needs a CLI with the native Loop commands, as
   [Check the Tessl CLI](cli-version.md#a-cli-that-reads-loops)
   says.
   `tessl loop list --project-id <project id> --all --json` lists the
   Loops. Only a listing that succeeded shows the factory takes no tickets.
   The one that takes tickets has a trigger (`kind` `event`) whose `on` holds
   `github:issues.labeled`, or `linear:Issue.create`,
   `linear:Issue.update` or both. Read its conditions with
   `tessl loop view <loop id> --json`, in that trigger's `when` in
   `data.attributes.triggers`:
   - **GitHub:** `event.label.name` is the label that hands an issue over.
     The starter also requires `event.issue.state` `open`.
   - **Linear:** `event.data.delegateId` is Tessl's Linear user for this
     project's installation, which is Tessl or Tessl EU when the workspace has
     both. The state
     an issue must be in is `event.data.state.name`, a state's name such as
     Todo, or `event.data.state.type`, a state type such as `unstarted`.

   For either, every condition in that trigger's `when` must hold for the
   ticket as it will be handed over. A trigger with the right label or
   delegate but another condition the ticket fails starts nothing: it is not
   the trigger that takes the ticket.

   A Linear handoff follows `on`. With `linear:Issue.create`, an issue
   created delegated and in that state starts. With `linear:Issue.update`
   alone, an issue created that way starts nothing: create it without Tessl
   as delegate, then make one update that sets Tessl as delegate and moves
   it to that state. With `linear:Issue.create` alone, an issue moved there
   later starts nothing.

   The trigger's `action` names the entry in `data.attributes.actions` that
   it runs, by that entry's `name`. When no entry has that name, the
   configuration is incomplete: say so and hand nothing over.
   `attributes.source.kind` says who owns the Loop: `app` when it was set
   up in Tessl, `repo` when it comes from `tessl.json`.

3. Take that action's `status`, or the Loop's `attributes.status` when the
   action has none. When it is `paused`, a ticket handed over now never
   starts, even after the Loop is turned back on. Say so, and hand it over
   only once it is active again.
4. No such Loop: the factory takes no tickets. Say so and offer
   [change-factory](../../change-factory/SKILL.md) to add one.

The trigger's event decides the skill: `create-github-issue` for a label,
`create-linear-issue` for a Linear delegate.

## What a ticket says

- **Title:** the change, in a few words.
- **Why:** one to three sentences on the problem and who it affects.
- **What to change:** the behavior wanted and the files or areas involved,
  as found in the repository, not guessed.
- **Not in scope:** only what the agent would otherwise be likely to sweep in.
- **Done when:** checks a reviewer can run: a command, a test, a page to
  open, a response to see.

Follow the repository's own way of writing tickets when it has one: a skill or
doc about tickets in the repository, or the shape of the last few tickets the
factory turned into merged pull requests. Write what you found in the
repository. Leave out what you did not check rather than guessing it.

## Size and order

- One ticket is one pull request that one run can finish. Split anything
  bigger into tickets that each leave the repository working.
- When one ticket needs another merged first, record it as a blocker and hand
  it over to Tessl now. Its first run sees the open blocker and waits, and the
  factory starts it again when its blockers close. A ticket that is not handed
  over is never started.
- Do not link to a page the agent may not reach, such as a private doc or a
  chat thread. Put the part that matters in the ticket.

## Before and after filing

- Show the person each ticket's title, body and blockers, and whether it
  starts work now or waits, before filing. Wait for their yes.
- The person who asked is the ticket's author and assignee. The factory
  builds the ticket for its assignee, or its author when it has none.
- Starting work uses the org's Tessl credits. `tessl org list --json` gives
  each org's `usage.credits`: `blocked` true means runs cannot start.
- After filing, give each ticket's link and say how to stop it: take it back
  from Tessl, as the skill that filed it says.
- Once the pull request exists, send changes as comments on the pull
  request, not as edits to the ticket or a new ticket.
