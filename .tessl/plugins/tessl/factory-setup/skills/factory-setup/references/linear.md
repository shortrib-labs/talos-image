# Linear prerequisites

Check [Regional setup](region.md) first. Run every command below with the
selected region's `--region` flag, and read only that region's connection,
teams and routes. When the person chose GitHub issues, perform none of the
checks. When Linear is unavailable in the region, say so and offer GitHub
issues in the same region.

Linear issue to PR needs Linear connected and a team routed to the project.
Check each, in order.

1. **Linear is connected to the workspace.** Run
   `tessl integrations view linear --workspace <workspace> --json`. If there is
   no connection, ask the user to connect Linear at the `webUrl` in that JSON,
   or from workspace settings, under Integrations, if it has none. If an
   entry in `integrations` has `connectionData.reconnectRequired` set to
   `true`, Linear is connected but has stopped working: say so, and ask the
   user to reconnect it at the same `webUrl`. Wait until they say it is done,
   then run the check again.
2. **A Linear team routes to this project.** Linear events reach the project
   only when a Linear team is mapped to it. Read the teams
   (`tessl api /experimental/workspaces/<workspace id>/integrations/linear/teams`)
   and the routes
   (`tessl api /experimental/workspaces/<workspace id>/integrations/linear/routes`),
   and name each route's project with `tessl api /v1/projects/<project id>`.
   When the organization holds the connection, the workspace lists only the
   routes to its own projects; read
   `tessl api /v1/orgs/<org id>/integrations/linear/routes` as well.
   A route's `linearTeamId` of `*` is the catch-all for teams without a route
   of their own, and a `projectId` of null ignores the team. When no team
   routes to this project, offer to route one here; do not fall back to
   GitHub issues without the person's say. Ask which team, and for that team
   say where its issues go now: nowhere, through the catch-all, or to another
   project, by name.
3. **Confirm, then route.** Before routing a team or setting up Ticket to
   PR, read back the tracker (Linear), the team, and the project it will
   route to. When the team routes to another project now, by its own route or
   the catch-all, say that this moves it: that project's factory stops
   getting the team's issues, including updates to issues it is already
   working on, and this one gets them. Wait for an explicit yes.
   Then save every route as you read it, with only that team's changed, and
   the `meta.revision` you read as `expectedRevision`:
   `tessl api -X PUT /experimental/workspaces/<workspace id>/integrations/linear/routes --input <file>`
   with `{"routes": [{"linearTeamId": "<id>", "projectId": "<id>"}, ...], "expectedRevision": "<revision>"}`.
   When it answers that the routes changed, read them again and confirm
   again. When it answers that the team already has a route in the
   organization, another workspace's project has it: say so, change nothing,
   and point to the organization's Linear settings. When the save is refused
   for permission, ask the person to map the team on the Linear integration
   page, at the `webUrl` above, with the same read-back, and wait.

A workspace can have both Tessl and Tessl EU installed in Linear. Use the
installation the selected region's `integrations view` returns. When it lists
more than one Linear entry, or the Loop's delegate does not match the
installation you read, stop and ask which Tessl app this project uses; do not
guess, and do not hard-code workspace or user ids. Tell the user which app
(Tessl or Tessl EU) to delegate issues to.

Tell the user how a person starts work: delegate a Linear issue to Tessl and
put it in an unstarted status, usually _Todo_. Both are needed: an issue in
_Backlog_ or _Triage_ will not trigger action by the factory until it moves to
an unstarted status. An unstarted status makes the issue eligible to start, not
certain to: an unanswered Tessl question or an open blocker still holds it.
To stop work on one issue, remove the
delegate or move the issue to Backlog, Triage, Completed or Canceled. The agent
reads the issue again before every comment and push, so this also stops a run
in progress from writing more; that run keeps using credits until it notices.
Moving the issue to a started state does not stop it, because the agent makes
that move itself when it starts.
