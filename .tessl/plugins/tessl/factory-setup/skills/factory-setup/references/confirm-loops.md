# Confirm the Loops appear

Tessl reads `tessl.json` from the default branch after a push and creates or
updates one Loop for each entry. A recent or successful sync time does not
prove that the Loops exist, so check for each Loop by its key.

1. List the expected Loops from the merged `tessl.json` on the default
   branch: one for each entry under `actions`, whether or not anything runs
   it, one for each trigger or schedule whose `action` is written inline,
   and one for each flat schedule that declares `skill` and `environment`
   directly instead of an `action`. Each Loop's key and action name is the
   `actions` entry's name, or the inline or flat entry's own name. For each,
   note the triggers and schedules that run it: an `action` that is the
   entry's name, or an object whose `use` is that name, runs that entry. An
   action that nothing runs expects no triggers.
2. Tell the user you are waiting up to 10 minutes for the Loops to appear.
   Then run
   `tessl loop list --project-id <linked project id> --all --json`
   once a minute, with the project ID setup chose, or `linkedProject.id` from
   `tessl project repair --json` now that the folder has a `tessl.json`.
   Always pass `--project-id`: without it the list is not limited to this
   project. The command reads every page or fails. The listing is
   unavailable when the command fails or says the project was not found,
   and incomplete when any entry's `attributes.project.id` is not the linked
   project's ID. Neither says which Loops exist: read again next minute, and
   never count a Loop as missing from it. In a complete listing, a Loop has
   appeared when an entry in `data` has `attributes.project.id` set to the
   linked project's ID, `attributes.source.kind` `repo`, `attributes.key`
   set to its key, an `attributes.actions[].name` equal to its action name,
   and `attributes.triggers[]` holding every trigger and schedule in the
   merged file that runs it: each by `name`, with `kind` `event` for a
   trigger or `cron` for a schedule, and `action` set to that action name.
   An action that nothing runs has an empty `triggers` list. A Loop with the
   same key whose `source.kind` is `app` is a Loop set up in Tessl and does
   not count.
3. Each minute, also run
   `tessl loop list --project-id <linked project id>` without `--json` from
   the repository root, and read only its sync warning, which is about the
   linked project. It prints the warning only when the list itself
   succeeds, so a failed command leaves the sync unchecked for that minute.
   If it warns that the last sync of `tessl.json` failed, stop waiting and
   run `tessl loop validate`. Tell the user that the sync failed, what
   `tessl loop validate` reports and its exit status, and that the
   configuration from this merge is not confirmed. A Loop a complete listing
   showed can still be live from an earlier sync, so report what it showed
   as step 5 says. No warning does not prove the sync worked; only the
   listing in step 2 does.
4. Stop when, in the same minute, a complete listing shows every expected
   Loop and this command succeeded with no warning. Then give the user the
   project's Loops link (the project's `webUrl` with `/loops` added). Do not
   give each Loop's `webUrl` from `tessl loop list`: that page returns Not
   Found.
5. If that has not happened after 10 minutes, stop waiting, and tell the
   user that setup is not finished. Report each case on its own: when the
   latest listing was unavailable or incomplete, say the Loops could not be
   confirmed and why, not that they are missing; when a complete listing
   lacked a Loop or one of its triggers, name what did not appear; when the
   warning check never succeeded alongside it, say the sync is unchecked.
   Name the expected Loops the latest complete listing did show matching,
   and any Loop it showed with the same key but other actions or triggers,
   which may be the earlier configuration still live. Then name each
   declaration from this merge that could not be confirmed.
   For a Loop that did not appear, check that the merge was to the default
   branch and that the environment name in `tessl.json` matches the
   environment you created. Then run `tessl doctor --automations` and
   explain each Event delivery warning and what to do. "The Tessl App is
   not installed on this repository" means the Tessl App cannot see it:
   give the links as [The Tessl App](../SKILL.md#the-tessl-app) says, and
   check again once the user says it is done.

A Loop removed from `tessl.json` is gone once a complete listing has no entry
with `source.kind` `repo` and its key.

## Example

This `tessl.json` declares two actions, two triggers, and one schedule:

```json
"actions": {
  "implement-linear": { "skill": "tessl/factory#implement-linear", "environment": "factory" },
  "triage": { "skill": "acme/ops#triage", "environment": "factory" }
},
"triggers": {
  "linear-issue-delegated": { "on": ["linear:Issue.create"], "action": "implement-linear" },
  "linear-issue-updated": {
    "on": ["linear:Issue.update"],
    "action": { "use": "implement-linear", "model": "<model>" }
  }
},
"schedules": {
  "weekly-digest": {
    "cron": "0 9 * * 1",
    "action": { "skill": "acme/ops#digest", "environment": "factory" }
  }
}
```

Expect three Loops. Trimmed to the fields this check reads,
`tessl loop list --project-id <linked project id> --all --json` returns:

```json
{
  "links": { "self": null, "next": null, "prev": null },
  "meta": { "count": 3 },
  "data": [
    {
      "id": "<id>",
      "attributes": {
        "project": { "id": "<linked project id>" },
        "key": "implement-linear",
        "source": { "kind": "repo" },
        "actions": [{ "name": "implement-linear" }],
        "triggers": [
          {
            "name": "linear-issue-delegated",
            "kind": "event",
            "action": "implement-linear"
          },
          {
            "name": "linear-issue-updated",
            "kind": "event",
            "action": "implement-linear"
          }
        ]
      }
    },
    {
      "id": "<id>",
      "attributes": {
        "project": { "id": "<linked project id>" },
        "key": "triage",
        "source": { "kind": "repo" },
        "actions": [{ "name": "triage" }],
        "triggers": []
      }
    },
    {
      "id": "<id>",
      "attributes": {
        "project": { "id": "<linked project id>" },
        "key": "weekly-digest",
        "source": { "kind": "repo" },
        "actions": [{ "name": "weekly-digest" }],
        "triggers": [
          { "name": "weekly-digest", "kind": "cron", "action": "weekly-digest" }
        ]
      }
    }
  ]
}
```

So:

- `implement-linear`, with two triggers of `kind` `event` calling
  `implement-linear`: `linear-issue-delegated`, which names it, and
  `linear-issue-updated`, which selects it with `use`.
- `triage`, with no triggers, because nothing runs it.
- `weekly-digest`, with one trigger, `weekly-digest`, of `kind` `cron`.

After a sync failure or a timeout, report what the listings showed as step 5
says, keep the new configuration unconfirmed, and do not go on.
