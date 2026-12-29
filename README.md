# talos-image

Custom Talos images for the Shortrib lab, built with Talos's imager on
Concourse (`concourse.shortrib.dev`) and uploaded to Prism Central for CAPX
to clone.

The image is the one gerbil and opossum boot (Image Factory schematic
`5f2e4b06…`: gvisor, iscsi-tools and spin, sd-boot, `openstack` platform)
plus our own system extension, `harbor-credential-provider`. That's the
kubelet credential provider that lets pods pull from `registry.shortrib.dev`
as their own ServiceAccount.

- `ci/pipeline.yml`: the `talos-image` pipeline. A new Talos v1.14 release, a
  new 0.x plugin release, or a change to what goes into the image builds a
  new image and uploads it to Prism as
  `talos-<version>-iscsi-spin-gvisor-hcp-v<plugin>-openstack.raw`. See
  `CLAUDE.md` for how that name is kept honest. Its `update-clusters` job
  then opens a PR on `lab.shortrib.net-clusters` (branch
  `bump/talos-worker-image`) setting each Talos cluster's
  `TALOS_WORKER_IMAGE` to the new image, or rewrites the one already open.
  Merging it is the rollout for clusters on straight rolls (gerbil replaces
  its workers); clusters on OnDelete (opossum) only get a new template.
- `ci/tasks/`, `ci/scripts/`: its tasks. Every task runs unprivileged.
  Uploads go through the `nutanix-image` resource type
  (`shortrib-labs/nutanix-image-resource`), pulled from
  `registry.shortrib.dev` with the pipeline's own Concourse ID token, so no
  registry credential is stored.
- `profiles/openstack-amd64-hcp.yaml.tmpl`: the imager profile.
  `render-profile` fills in the Talos version and resolves each extension in
  `profiles/official-extensions` to the digest that version's extensions
  catalog lists, so a Talos bump needs no hand-pinned digests.
- `extensions/harbor-credential-provider/`: the extension's manifest and
  build script. The build is reproducible: the same release always gives a
  byte-identical tarball.
- `docs/spike-imager-on-concourse.md`: the spike that showed this works.

## Setting the pipeline

The pipeline belongs to the `platform` team:

```sh
fly -t shortrib-platform login -c https://concourse.shortrib.dev -n platform
fly -t shortrib-platform set-pipeline -p talos-image -c ci/pipeline.yml
```

It reads two secrets from Vault's `concourse` mount, under `platform/talos-image`
(Concourse looks secrets up under the team's own path):

| Path | Fields | What |
|---|---|---|
| `github_deploy_key` | `value` | Private half of this repo's read-only deploy key |
| `prism` | `username`, `password` | A Prism Central user that can list, create and upload images, and view clusters |
| `clusters_github_token` | `value` | Fine-grained GitHub token for `shortrib-labs/lab.shortrib.net-clusters` only, with read and write on contents and pull requests |

## Running a task by hand

Each task can run with `fly execute`. For example, the extension, from a
release downloaded into `plugin/` (the binary, `SHA256SUMS` and a `version`
file):

```sh
fly -t shortrib-platform execute -c ci/tasks/build-extension.yml \
  -i source=. -i plugin=plugin -o extension=extension
```

`build.sh` also runs locally: `extensions/harbor-credential-provider/build.sh out.tar`
downloads the release with `gh` when no release directory is given.
