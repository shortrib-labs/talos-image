# Check the setup hook in the cloud

The fresh-clone check runs the hook on the user's machine. This check runs it
on the cloud machine before the change reaches the default branch. Each check
is one cloud run that runs the script to prove it works before it merges, and
it uses credits; say so in one line when you start it, without asking. Run it
again after each fix to the hook.

The check runs a branch's hook, so it starts only after the user has agreed to
push when going live: the setup branch, or, when the user pushes straight to the
default branch, a temporary branch named `tessl-check-hook`, deleted once the
check is done. Push to the default branch only once the hook passes.

1. Launch the check from the default branch, with the environment, the agent
   and model, and the `--cwd` the actions use, naming the branch to check. The
   check runs the hook with this run's own `AGENT` and `WORKDIR`, so a
   different agent or `--cwd` checks the hook against values the actions
   never give it:

   ```
   tessl launch skill tessl/factory-setup#check-cloud-setup --cloud \
     --repo <owner/repo> --base-branch <default branch> \
     --environment <environment> --agent <agent> --model <model> \
     [--cwd <subdirectory>] \
     --instructions "Branch: <branch>" \
     --label "Check the setup hook" --no-wait --json
   ```

   Read the automations' action from `tessl loop view <loop id> --json` for
   one Loop: the "Implement ticket" Loop when there is one, otherwise the
   "Learn from agent runs" Loop (named "Agent Retro" when set up earlier).
   First find the relevant trigger in `data.attributes.triggers`: in the
   "Implement ticket" Loop, the trigger that takes tickets, picked by its
   `on` and its `when` conditions as step 2 of
   [Writing a ticket for the factory](writing-factory-tickets.md)
   says, not any other trigger on an issue event, such as one for a closed
   issue; in the "Learn from agent runs" Loop, its schedule, of `kind`
   `cron`. The action is the
   entry in `data.attributes.actions` whose `name` is that trigger's
   `action`. When no entry has that name, say the Loop's configuration is
   incomplete and stop.

   `<subdirectory>` is that action's `workdir`; leave `--cwd` out when it has
   none. That workdir is relative to the repository root and `--cwd` to where
   the command runs, so run it from the repository root.

   `<environment>` is that action's `environment.name` when it names one,
   whether the Loop is set up in Tessl or comes from `tessl.json`. When that
   environment has an `unusable` entry, runs cannot use it: tell the user its
   `message`, and do not launch the check until they have fixed it. When the
   action names no environment (`environment` is null), runs use the
   project's default, so read
   `tessl api /v1/projects/<project id>/repository-reach`. When its
   `data.attributes.defaultEnvironment` names one, use that name. When
   `defaultEnvironment` is null but `defaultEnvironmentSource` is not, the
   project names a default that does not resolve: tell the user, and do not
   launch the check until it is fixed. Say where it is fixed: in `tessl.json`
   when the source is `repo`, and in the project's settings when it is `app`.
   When both are null, the project has no default: use the one the
   automations use, `<repo>-factory`, and create
   it with `--github-access read` when it does not exist. The check only
   reads the branch, so read access is enough. When that read fails, say
   so and do not launch the check.
   Take `<agent>` and `<model>` from a pair `tessl launch models --workspace <workspace> --json` lists
   (it spells `claude` as `claude-code`), or leave `--model` out when the list
   has a `default` pair. The default branch has no hook yet on a first setup,
   so the run starts and the agent runs that branch's hook itself. A hook
   that fails while Tessl prepares the run leaves no output; one the agent runs
   keeps it. The command answers `{launchRunId, status: "created"}`: the run
   is created, not finished. Keep `launchRunId` and give the user the run's
   link, `data.webUrl` from `tessl launch view <launchRunId> --json`.
   Run the command once. When it fails, or succeeds but prints no
   `launchRunId`, do not run it again or create the run another way, such as
   through `tessl api` or another host: a run may have been created. Show
   the error or output and say the hook is unverified.

2. Once a minute, for up to 10 minutes, read
   `tessl launch view <launchRunId> --json`.
3. When `data.attributes.status` is `completed` and
   `data.attributes.outcome.status` is `succeeded`, give the user
   `data.attributes.result.summary`: the hook passed twice, the `AGENT` and
   `WORKDIR` it ran with, and what the machine has. Then go back to the step that asked for the check.
4. When `data.attributes.outcome.status` is `failed`, show
   `data.attributes.result.summary` and the hook's output in
   `data.attributes.result.reason`, fix the hook on the branch, push, and
   check again.
5. When the run itself fails, read
   `tessl launch progress <launchRunId> --filename prepare-subphases.json`:
   `first_failed` names the step, and `cloud-launch-setup` means the default
   branch's own hook failed. A `failureReason.code` of `WORKER_START_FAILED` or
   `WORKER_LOST` does not say on its own whether the machine or the setup
   failed: read its message. When it names a failed step, a repository that
   could not be reached or a setup that never ran, check that first. Launch
   the check again once. A repeat alone does not show the cause: when the
   message names a failed step or a repository, fix that; when it says the
   setup never ran or never exchanged its identity and the hook does run
   it, or it only says the machine stopped or was gone, say the hook is
   unverified and tell the user to contact Tessl support with the run ID.
6. For any other result (cancelled, no outcome, or still pending after 10
   minutes), say so, give the run's link, and say the hook is unverified.
