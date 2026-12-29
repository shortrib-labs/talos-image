# Set up automations in Tessl

"Ship tickets", "answer reviews and fix checks", "follow ticket changes", "fix
merge conflicts", and "Learn from past work" are set up in Tessl directly, the same way the web app
sets them up: no `tessl.json` entries, no pull request, and they are on as
soon as the call returns. Every other starter is set up in `tessl.json`.

Call these with `tessl api`, which uses the user's own login. `<project id>`
is the project's id from [The project](../SKILL.md#the-project), or, when
this folder has a `tessl.json`, `linkedProject.id` from
`tessl project repair --json`; `<org id>` is the organization [The
project](../SKILL.md#the-project) chose.

When offering Loops, briefly explain their purpose, what triggers them, their
scope, and that runs use credits. Enable them when the user requests or
accepts the offer; a question about a capability is not itself a request to
enable it. Do not ask for confirmation again when their request is already
clear.

## What is there already

Reading Loops needs a CLI with the native Loop commands, as
[Check the Tessl CLI](cli-version.md#a-cli-that-reads-loops) says.

Before you set anything up, list the project's Loops:
`tessl loop list --project-id <project id> --all --json`. Each entry's
`attributes.source.kind` is `app` for a Loop set up in Tessl and `repo`
for one from `tessl.json`, `attributes.label` is its name, and
`attributes.actions[].skill` is the skill it runs. Only a listing that
succeeded says what the project has; when the command fails, try again
before setting anything up.

- Do not set up an automation the project already has, from either source.
  Say it is already on.
- When `tessl.json` already has the "ship tickets" or "answer reviews" actions
  (an action whose skill is `tessl/factory#implement-github-issue`,
  `#implement-linear`, `#shepherd`, or `#follow-ticket-changes`), do not set up
  Ticket to PR in Tessl as well: Tessl would run both, and two agents would
  answer the same pull request. Keep the `tessl.json` ones, and say so.

## Ticket to PR

Apply [Regional setup](region.md) first. Always send the chosen issue
source, GitHub or Linear, in both the plan query and setup body below;
omitting it defaults to Linear. Keep every call in the selected region.

One call sets up the automations together: "ship tickets" (Tessl's
name: Implement ticket), "answer reviews and fix checks" (Shepherd PR),
"follow ticket changes", and "fix merge conflicts" (Merge conflict sweep),
which after each push to the default branch starts "answer reviews and fix
checks" on every Tessl pull request that now conflicts. On a public
repository, or one whose visibility GitHub does not report, it sets up the
first three only.

1. Check the Tessl App can reach the repository:
   `tessl api /experimental/projects/<project id>/factory/helper-access`.
   `data.attributes.status` is `accessible`, `missing`, or `unavailable`
   (Tessl could not check; try again shortly). When it is `missing`, give
   the user the GitHub App links as [The Tessl App](../SKILL.md#the-tessl-app)
   says, wait until they say it is done, and check again.
2. Read the plan:
   `tessl api '/experimental/projects/<project id>/factory/ticket-to-pr?issueSource=github&label=tessl'`
   for GitHub issues, or `?issueSource=linear` for Linear. Each entry in
   `data.attributes.loops` is one automation, with its triggers, and an
   `existingLoopId` when the project already has it; `data.attributes.issueSource`
   is the source setup will use. `data.attributes.multiRepo` is read as
   [Which repositories the factory works on](repositories.md) says. When `data.attributes.setupRefusal` is set,
   the project already takes tickets through the Loop it names, and setup will
   refuse: tell the person its `message` and stop.
3. What it creates, for the person: the automations the plan lists, with one
   shared cloud environment that Tessl sets as the project's default. It has
   GitHub write access and, for a Linear factory, Linear access. Automations
   that need the same access run in it. A Loop that needs different access keeps an environment of its own, so
   the shared one never widens what any Loop may do: "fix merge conflicts" only
   reads GitHub, and on Linear "shepherd PR" only reads Linear. When the
   project's default already gives those automations their access and lists
   every repository they need, Tessl creates no shared environment: they
   inherit that default, which setup leaves as it is. A project with another
   default, its own factory environments or Loops keeps them; setup does not
   migrate them. When the person chose additional repositories, the shared
   environment lists them too, as [repositories](repositories.md) says.
   Anyone who can add the label to an issue can start one, which on
   GitHub needs triage access. On Tessl's pull requests, on a private or
   internal repository, any comment from someone who is not a bot starts a
   round, and so does any review except one by the Tessl App itself,
   including Code Review's; a passed or failed check does too. On a public
   repository, comments and reviews start a round only from the people on
   the list setup is given, and checks start nothing. The list is
   `data.attributes.repository.maintainers` from the plan unless the person
   changes it.
   The model, the environment and what starts each one cannot be changed on these
   automations; the `change-factory` skill moves all four into `tessl.json`
   for that.
4. On a public repository, or when its visibility is unknown, do not make this
   call until the person has answered "Continue with these defaults?" with an
   explicit yes, as [Public repositories](../SKILL.md#public-repositories)
   says.
5. Set it up. Write the body to a file and send it:
   `{"issueSource": {"type": "github", "label": "tessl"}}`, or
   `{"issueSource": {"type": "linear"}}`. On a public repository, when the
   person wants someone added to or removed from the list, also send
   `"allowedGitHubUsernames": ["<login>", ...]` with everyone who should be
   on it; without it, setup uses the maintainers. Then run
   `tessl api -X POST /experimental/projects/<project id>/factory/ticket-to-pr --input <file>`.
   It creates the label if it is missing. The answer's
   `data.attributes.loops` lists each automation's `actionName`, the `id` of
   its action, `created`, false when the project already had it, and `loop`:
   the `id` of the Loop the action belongs to, as `tessl loop list` shows it,
   and the action's `actionName` in that Loop. Tessl can set the automations
   up as the actions of one Loop, keyed `ticket-to-pr`; they then share one
   `loop.id`, and Merge conflict sweep's action is named `sweep`. Otherwise
   each is a Loop of its own and its `loop.id` is its `id`. An answer with no
   `loop` is from a Tessl that sets up only separate Loops: read each `id` as
   the Loop's. Call it once: a second call on the same project is refused,
   because the project then takes tickets.
6. Check every entry of the answer's `data.attributes.loops` against
   `tessl loop list --project-id <project id> --all --json`: its `loop.id` is
   the `id` of a listed Loop, and that Loop's `attributes.actions` holds an
   action whose `id` is the entry's `id` and whose `status` is `active`.
   Name any that is missing or paused, by its `actionName`. Never look an
   entry's own `id` up as a Loop: for an action of a Loop with several, the
   listing does not show it.
   When reporting the project default by name, read
   `data.attributes.defaultEnvironment` from
   `tessl api /v1/projects/<project id>/repository-reach`. Use that name;
   when it is null, say the project has no default.

When it refuses:

- "Connect the Tessl App to this repository": step 1 failed; fix the access
  and try again.
- Missing organization permission: the first setup creates the environments,
  which needs `environment.write` on the organization. [Check
  permissions](permissions.md) and ask for exactly that.
- Linear: it needs the Linear connection and a team routed to the project;
  follow [Linear prerequisites](linear.md).
- "Tessl could not find anyone with the maintain or admin role on this
  repository", or "Nobody is on the list of people who can start runs": a
  public repository needs someone who can start runs by commenting or
  reviewing. Ask the person who should, and set up again with their usernames in `allowedGitHubUsernames`.
- "GitHub has no user named": a username in `allowedGitHubUsernames` is not
  a GitHub user. Check the spelling with the person, then set up again.
- "Could not read who maintains this repository on GitHub": try again in a
  minute; if it keeps refusing, show the message and stop.
- "This project already takes tickets": a Loop of the project, active or
  paused, already starts on labelled GitHub issues or Linear issues delegated
  to Tessl. Name that Loop to the person and stop; setup runs only once that
  Loop is gone.
- Anything about additional repositories, such as "Only an organization
  admin can choose", a repository that is public or not reachable, or an
  existing default or environment: [repositories](repositories.md) says what
  to tell the person.
- Anything else: show the `message` it returns, in plain words, and stop.

## The first ticket

Offer open issues and a starter issue you propose from the checked-out repository.

When the home is not the checked-out repository, the checkout says nothing
about the home: offer no suggested issue, only open issues or a task the
person writes, and file a GitHub issue through Tessl as below, which files it
in the home, not with create-github-issue.

- **Open issues**
  - GitHub: `tessl api /experimental/projects/<project id>/factory/implement/github-issues`
    lists them (`number`, `title`, `url`). Offer the first five by title, as the
    web does. Give one to Tessl with
    `tessl api -X POST /experimental/projects/<project id>/factory/implement/github-issues/<number>/label`.
  - Linear: `tessl api /experimental/projects/<project id>/factory/implement/issues`
    lists them (`identifier`, `title`, `url`, `state`); offer the first five.
    Delegate one with `tessl api -X POST /experimental/projects/<project id>/factory/implement/delegate --input delegate.json`
    and `{"issueId": "<the entry's id>"}` in `delegate.json`.
- **Suggested issue:** read the checked-out repository's agent instructions,
  source, tests, documentation and CI configuration. Find one concrete,
  useful change small enough for a first pull request, supported by what you
  actually read. Check the open issues above to avoid duplicating one.
  - Draft a specific `title` and a complete `body` with the problem, evidence
    and relevant file paths, the intended change, scope limits, acceptance
    criteria and how to validate it. Do not invent a problem or use a generic
    documentation task as a fallback.
  - Keep the draft's title and body together. Offer its title, why it helps
    and the repository evidence; let the person read the full body before
    choosing.
  - If the checkout is unavailable or gives too little evidence for a useful
    suggestion, say so. The choices are an open issue, a task the person
    writes, or nothing. Never substitute a generic ticket.
- **A task the person writes:** ask for the title and the description.

Nothing is created, labelled or delegated until the person chooses. File a
chosen suggestion with its exact `title` and complete `body`, unchanged.

When you have the tracker's own tools, file it as the person: for GitHub
issues, `gh` logged in, follow [create-github-issue](../../create-github-issue/SKILL.md);
for Linear, a Linear MCP server or the person's `LINEAR_API_KEY`, follow
[create-linear-issue](../../create-linear-issue/SKILL.md). The person then owns
the issue. Without them, file it through Tessl as below, and say the issue is
filed by Tessl's app rather than by them. Write
the request to a `.json` file from the selected draft, without rewriting or
shortening the body:
`{"title": …, "body": …}` for GitHub, sent with
`tessl api -X POST /experimental/projects/<project id>/factory/implement/github-issues --input issue.json`,
or `{"teamId": "<routed team id>", "title": …, "description": <the body>}` for
Linear, sent to `…/implement/issues` the same way. Choosing a different
suggestion replaces the title and body together. If the person edits the
title, keep the body only when they confirm it still fits; a task they write
never reuses a suggestion's body.

## Learn from past work

`tessl api -X POST /v1/orgs/<org id>/projects/<project id>/loops/learn-from-past-work --input <file>`
with a body naming the automations the user chose:

```json
{
  "loops": {
    "learn-from-review-feedback": {
      "cadence": "weekly",
      "additionalContext": ""
    },
    "learn-from-agent-runs": { "cadence": "weekly", "additionalContext": "" },
    "tune-review-lenses": { "cadence": "weekly", "additionalContext": "" },
    "turn-findings-into-tickets": {
      "cadence": "weekly",
      "additionalContext": "",
      "environment": { "id": "<environment id>" }
    }
  }
}
```

Turn findings into tickets files tickets, so it needs an environment that can
write a GitHub or Linear issue. Read the choices first with
`tessl api /v1/orgs/<org id>/projects/<project id>/loops/learn-from-past-work`:
`data.attributes.ticketEnvironments` lists the project's environments with that
access, the Loops that use each, whether the user may create one, and a
`suggested` choice. Offer the suggestion, usually the environment "ship
tickets" takes tickets with, and send `{ "id": "<environment id>" }` or
`{ "create": true }`. Creating one makes an organization environment with
GitHub write access, plus Linear write access when Linear is connected, and
needs an organization admin.

Each entry in the answer's `data.attributes.loops` has the automation's key
in `id` and an `outcome`: `created` or `already-set-up`, or `refused` with a
`reason`. A refused one does not stop the others: tell the user each
refusal's reason. Tessl creates the read-only environment Learn from agent
runs uses.

A `created` or `already-set-up` entry says where the automation lives:
`loopId` is its Loop's ID, `action` is its action's name in that Loop, and
`scheduleId` is that action's ID. In a project new to Learn from past work
the automations are actions of one Loop, so they share a `loopId`; an
automation set up earlier is a Loop of its own, whose `loopId` equals its
`scheduleId`. An answer with no `loopId` comes from an older Tessl: use
`scheduleId` as the Loop ID.

Check each one in `tessl loop list --project-id <project id> --all --json`:
find the entry whose `id` is the `loopId`, then the entry of its
`attributes.actions[]` whose `id` is the `scheduleId`, and read that action's
own `status`, since the Loop reads `active` while any action is. A `paused`
one that was chosen as `manual`, or added while every other action of the Loop
was paused, is expected: say it runs only when started or resumed. Name its
schedule from the `cron` and `timezone` of the `attributes.triggers[]` entry
whose `kind` is `cron` and whose `action` is the action's `name`. One that
was `already-set-up` keeps its own cadence, which can differ from the one
this request sent. Name any `loopId` the listing does not show, and any
`scheduleId` its Loop does not list.

A refusal that says the Loop is defined in `tessl.json` means the project
moved Learn from past work into the file: add the automation to its
`loops.learn-from-past-work` entry there, never by another setup call.

## Stop, pause, or change one later

The `<loop id>` is the Loop's `id` in `tessl loop list`.

- Pause or resume one: `tessl loop pause <loop id>` and
  `tessl loop resume <loop id>` change every action of the Loop. Pausing
  prevents automatic starts; runs already active continue and manual runs
  stay possible. For one action of a Loop with several, add
  `--action <action name>` (a name from `data.attributes.actions[].name` in
  `tessl loop view <loop id> --json`), only when `tessl loop pause --help`
  lists `--action`; otherwise tell the person their CLI pauses only the whole
  Loop and to update it. An action's own id given to `tessl loop pause`
  without `--action` still pauses its whole Loop. Confirm a one-action pause
  by that action's `status`, since the Loop reads `active` while another
  action is.
- Remove one, only when the person asks to: `tessl loop delete <loop id>`
  archives it. Tessl refuses for a Loop from `tessl.json` and for a managed
  Loop, one with `attributes.managed`: show the refusal; a `tessl.json` Loop is removed by taking
  it out of the file. Calling the setup route again sets up the removed ones
  only once the project takes no tickets, so not while Implement ticket is
  still there. When Ticket to PR is one Loop keyed `ticket-to-pr`, deleting
  it removes all its automations, and the setup route adds none beside it
  while it exists.
- Send each pause, resume or delete once, on the Loop's public `id`, and
  only the one the person asked for. Then read that same Loop with
  `tessl loop view <loop id> --json`. A pause or resume is confirmed by
  `data.attributes.status` (`paused` or `active`). A delete is confirmed only
  by a non-null `data.attributes.archivedAt` on that view: an archived Loop
  keeps the `status` it had, and its absence from `tessl loop list` alone
  does not confirm it. When the command's outcome is uncertain (it failed
  with "Outcome unknown.", was interrupted, or its output cannot be read),
  the view fails, or the field has not changed, do not send the command
  again and do not try another command or route. Read the same Loop again a
  few times over a minute or two: with `tessl loop view`, or for a pause or
  resume, the scoped `tessl loop list --project-id <project id> --all --json`.
  If no read shows the change, tell the person the result is unconfirmed,
  with the `status` or `archivedAt` you last read or that the read failed.
- Any other change, such as instructions like "run the linter before you
  push", the model, the environment, or who can start it: move it into
  `tessl.json`, then change it there. All of the project's Loops set up in
  Tessl move together. Never edit a Loop set up in Tessl through
  the API.

## Move a Loop into tessl.json

Move every Loop the project has set up in Tessl that can move, together, in
one pull request, whichever one the change is for: the four Ticket to PR Loops, and
the Learn from past work Loops the project has, which may be none. A Ticket
to PR set up as one Loop keyed `ticket-to-pr` is an `install` and moves on
its own, as step 1 says. Moving
opens a pull request on the repository, so ask the person first and show them
the plan it writes.

A move writes in the format Tessl writes on that instance, and the preview
says which (`format`):

- `top-level`: each Loop's action under `actions`, its triggers under
  `triggers` and `schedules`, and a `repoKey` such as
  `actions:ship-tickets` (the block, a colon and the key).
- `inline`: one `loops.<key>` entry per Loop, holding its `actions`,
  `triggers` and `schedules`, and a `repoKey` such as `loops.nightly`. Its
  actions are then started from outside the Loop by a qualified address,
  `nightly/nightly` (the Loop's key, a slash and the action's name).

Handle whichever the preview returns; never assume one.

1. List the Loops to move:
   `tessl loop list --project-id <project id> --all --json`, which leaves
   archived Loops out. Take every entry whose `attributes.source.kind` is
   `app`, paused ones included, and keep their `id`s, `attributes.kind` and
   `attributes.status`, in the listing's order unless the person asks for
   another; that order is the set's order from here on. An `app` entry whose
   `kind` is `install` moves on its own, never in the project move: leave it out of the set, tell the person it is a
   separate move, and move it, when they agree, through the single move of the
   `schedule-migrate` skill, or **Move to tessl.json** on its page.
2. Preview the whole set, in order, in one read:
   `tessl api "/experimental/projects/<project id>/move-to-repo/preview?loopId=<id 1>&loopId=<id 2>"`,
   one `loopId` per Loop, at most 10. It writes nothing. `data.attributes`
   gives `plan`, `format`, `repository`, `manifestPath`, `defaultBranch`,
   `createsManifest`, `defaultEnvironment` when the move also names the
   project's default environment in the file, and for each Loop in `loops[]`: its `id`, `name`,
   `repoKey`, every entry it adds under `actions`, `triggers`, `schedules`
   and `loops`, its `addresses` and its `warnings`.
   - A 409 refuses the whole set; its `message` names the Loop
     (`Loop <name> (<id>): …`), for example one a Tessl setting manages,
     which stays in Tessl and cannot move at all, one an initiative starts by
     a name the move changes, one whose input names a Loop left out of the
     set, or a key the file already declares. Explain it. When the `message` asks to
     move another Loop with it ("Move both together"), offer the set with
     that Loop added; otherwise offer the set without the named Loop. Preview
     the new set only once the person agrees to it.
   - A 404 whose `message` names a Loop id means it is not a Loop of this
     project: take it out and preview again.
   - Any other 404 is either a person without edit access to the workspace
     or a Tessl that has no project preview yet. Read one Loop's
     `tessl api /experimental/loops/<loop id>/manifest-entries`: when it has
     a `plan`, the person cannot move these Loops; say a workspace editor has
     to, and stop. When it has none, use the older preview below.
3. Show the person what the pull request writes: the `repository`,
   `manifestPath`, whether it creates the file, the `format`, the
   `defaultEnvironment` when there is one (the file then also gets a
   top-level `environment` naming it, because the web setup chose it and the
   file names none; once it merges, the default is changed only in the
   file), then Loop by
   Loop in order its entries as JSON, every `addresses` pair whose `from`
   and `to` differ (a script, initiative or `tessl action trigger` that
   starts `from` must start `to` once it merges), and its warnings in plain
   sentences: `renamed`, `reference-rewritten` (an input now names another
   moved Loop's new name or address), `external-reference` (something
   outside the set still names a moved action by its old name, and the move
   does not change it), `paused` and the rest. Make no call until they agree
   to that plan.
4. Move them in one call. Write
   `{"loopIds": ["<id 1>", ...], "plan": "<plan>"}` to a file, with the ids in
   the previewed order and the `plan` from that preview, then
   `tessl api -X POST /experimental/projects/<project id>/move-to-repo --input <file>`.
   It opens one pull request from the default branch:
   `data.attributes.pullRequestUrl`. `data.attributes.loops[]` must hold
   exactly the agreed ids, each with the `repoKey` the preview gave it; when it
   does not, tell the person before they merge. When these Loops already wait
   on one pull request, the same call returns it.
5. A 409 that says the Loops or `tessl.json` changed since the preview moved
   nothing. Preview the same set again, show what changed, and send the new
   `plan` only once the person agrees to it. Any change of the set or its
   order needs a fresh preview too. Any other 409 is a refusal, handled as in
   step 2; one that says some of the Loops are already being moved by another
   pull request comes with its link, which has to merge or close first.
6. When the reply is lost or cannot be read, do not call again, and check
   only by reading. List the Loops again and read
   `attributes.pendingMove.pullRequestUrl` on each original `id`, then that
   pull request's state on GitHub. A link there means the move was opened and
   waits on that pull request; once it merges, check the Loop as step 10
   says before calling it moved. When a read fails, a Loop has no link, or
   the result is not confirmed, the outcome for that Loop is unknown: say so,
   and do not call it failed.
7. Compare the pull request with the plan before the person merges: read
   `manifestPath` at the pull request's head
   (`gh api -H 'Accept: application/vnd.github.raw' "repos/<owner/repo>/contents/<manifestPath>?ref=<head branch>"`)
   and check that each previewed entry is there:
   - for `top-level`, under its block with the same value (compare parsed
     JSON, not text);
   - for `inline`, as `loops.<key>` written exactly as previewed, key order
     included: compare the compact JSON of each, in its own key order
     (`jq -c '.loops["<key>"]'`, never `jq -S`). Sync adopts the moved Loop
     only when the merged entry's text matches what the move recorded, so a
     reordered entry with the same values is refused and the Loop set up in
     Tessl keeps running. Tell the person that any edit to that entry before
     it merges, reordering included, stops adoption.

   The file's other entries must be unchanged, except a new top-level
   `environment` equal to the preview's `defaultEnvironment`: name it to the
   person as part of the plan, not as a difference. Give the person the
   link, every other difference and every warning. Its keys must not change
   before it merges: a renamed key makes Tessl add a second Loop while the
   old one keeps running.

8. **Move all loops to tessl.json** on the project's **Loops** tab shows the
   same preview and sends the same request; **Move to tessl.json** on a
   Loop's page moves only that Loop.
9. A refusal about the Tessl App means it cannot reach the repository: get it
   there as [factory-setup](../SKILL.md#the-tessl-app) says.
10. Once the pull request merges, Tessl replaces each Loop with the one
    `tessl.json` declares, keeping its `id` and runs. The default branch has
    synced for a Loop once its `attributes.source.commit.sha` is the merge
    commit or a later one and its `attributes.pendingMove` is null. Read
    `tessl loop list --project-id <project id> --all --json` and check, for
    each of the original `id`s: `attributes.project.id` the project's,
    `attributes.source.kind` `repo`, the `attributes.status` it had before (a
    paused Loop stays paused), and its place in the file:
    - for a `repoKey` such as `actions:ship-tickets`,
      `attributes.source.declaredIn`, a colon and `attributes.key` equal it
      (the bare `key` never does);
    - for a `repoKey` such as `loops.nightly`, `attributes.kind` is
      `install`, `attributes.source.declaredIn` is `loops`, `attributes.key`
      is `nightly`, and each `addresses[].to` of the preview is that key, a
      slash and one of the Loop's `attributes.actions[].name`.

    From then on change them there, through a branch and a pull request.

**An older Tessl with no plan.** When the single preview has no `plan`, the
server takes no plan, so step 2 is one read per Loop:
`tessl api /experimental/loops/<loop id>/manifest-entries`, whose
`data.attributes` gives the `repoKey`, the entries and the `warnings`. A
409 rules that Loop out; its `message` says why. A preview describes its Loop
alone, and a `project-move-differs` warning says what moving it with the
others changes. Show them as step 3 says, then send `{"loopIds": [...]}`
alone in step 4: the server checks the whole set and can give a Loop another
key than its preview, so keep each `repoKey` from the reply.

None of these cancels a run already in progress.
