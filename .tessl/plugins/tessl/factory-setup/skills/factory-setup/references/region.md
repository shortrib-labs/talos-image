# Regional setup

Use the same plugin in both regions. Keep every Tessl command, including
login and plugin installation, in the region of the person's account.

- An EU account uses `eu.tessl.io`. For an EU setup, pass `--region eu` on
  every `tessl` command, including commands in linked references. The flag
  selects that command's region. A successful EU login also replaces the
  saved session and sets the saved default region to EU; environment and
  repository pins can override that default. Explain this before asking the
  person to log in. Leave repository region pins and other saved settings
  unchanged.
- Keep an existing region choice. Use the person's account URL or the
  selected region in their request, CLI invocation, or `tessl.json`. If those
  disagree, ask which account to use before creating anything. If the region
  is unknown, ask which Tessl site they use; do not infer it from geography.
- Use the `webUrl` values returned by commands for browser links. EU links
  stay on `eu.tessl.io`; a link to the other region is a reason to stop and
  check the selection, not to move the setup there.
- Both regions offer Linear and GitHub issues. Check Linear in the selected
  region only, with that region's `--region` flag and `webUrl`; a Linear
  connection in the other region does not count.
- Choose the issue source from what the person asked for and what the region
  shows:
  - The person chose GitHub issues: use them and skip every Linear check.
  - The person chose Linear, or did not choose: use Linear when it is
    connected and a team routes to this project. When it is connected and
    routes no team here, offer to route one, as [Linear
    prerequisites](linear.md) says. When Linear is not connected, or needs
    reconnecting, give that guidance, or offer GitHub issues in the same
    region. If the person did not choose, offer GitHub issues. Do not change
    the source without their say.
  - When Linear is unavailable in the region, say so and offer GitHub issues
    in the same region. Never move to the other region to get Linear.
- When the project already takes tickets, setup refuses, as [Ticket to
  PR](set-up-in-tessl.md#ticket-to-pr) says. An existing Linear or GitHub
  intake Loop in either region is respected: do not add a second intake Loop
  or change regions.

If the plugin has no published version in the selected registry, report that
availability gap. Do not install from the other region to work around it.
