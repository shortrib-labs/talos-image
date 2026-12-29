# Browser links

Where each link comes from:

- **Project:** the web app's `/go/projects/<project id>`; when this folder
  has a `tessl.json`, `webUrl` from `tessl project repair --json`.
- **Project Loops:** the project link with `/loops` added.
- **GitHub App:** `installUrl` from
  `tessl integrations view github-app-agent --json` when the app is not
  installed. When it is installed on the account that owns the repository,
  that entry's `manageUrl` in `integrations` (GitHub repository access for
  that installation) first, then `webUrl` from the same output. When no entry
  is on that account, `webUrl`, and ask the user to install the app on the
  owner's account.
- **Code Review:** `webUrl` from
  `tessl integrations view github-app-code-review --json`.
- **Linear:** `webUrl` from
  `tessl integrations view linear --workspace <workspace> --json`.
- **Environment:** `webUrl` from `tessl environment view <env> --json`.
- **Loop:** the Project Loops link. No `tessl loop` command prints a working
  link to one Loop: the `webUrl` in `tessl loop list` opens a page that
  returns Not Found.
- **Run:** `data.webUrl` from `tessl launch view <run id> --json`, or
  `webUrl` of its entry in `tessl launch list --json`.
