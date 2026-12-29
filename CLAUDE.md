# talos-image

Builds the Talos disk image our CAPX clusters boot and uploads it to Prism
Central. The README covers layout, secrets and running tasks by hand.

## Image names

Images land in Prism as
`talos-<talos>-<EXTENSIONS>-<plugin>-openstack.raw`, for example
`talos-1.13.14-iscsi-spin-gvisor-hcp-v0.3.0-openstack.raw`. Clusters refer to
an image by this name, so it has to say what's in the image.

`EXTENSIONS` is hard-coded in `ci/tasks/describe-image.yml`. **Change it
whenever the set of extensions in the image changes**: an entry added to or
removed from `profiles/official-extensions`, or an extension of our own
added under `extensions/`.

Keep it short. Use a brief name for each extension rather than its full
name, the way `hcp` stands for harbor-credential-provider and `iscsi` for
iscsi-tools, and join them with `-`. Reuse an existing short name when an
extension already has one, and don't reorder the existing ones: a reorder
renames the image without changing what's in it.

The Talos and plugin versions come from the pipeline's resources, so a
version bump needs no edit here.

If you change the image some other way the name doesn't show (profile
options in `profiles/openstack-amd64-hcp.yaml.tmpl`, how an extension is
packaged), the upload fails on purpose: each image's Prism description
records a hash of its rendered profile and extension tarball, and an
existing image with the same name but a different hash stops the build.
Make the name say what changed, or bump a version, rather than deleting the
old image so the upload goes through. Clusters may still be booting it.

## Working here

- Changes land by PR on `main`. The pipeline's `update-pipeline` job applies
  `ci/pipeline.yml` from `main` itself; only the very first `fly set-pipeline`
  was by hand.
- The pipeline belongs to Concourse's `platform` team. Its secrets are in
  Vault under `concourse/platform/talos-image`.
- Every task runs unprivileged. The v1.13 imager needs no loop devices
  (`docs/spike-imager-on-concourse.md`); don't add `privileged: true`.
- Extension builds are reproducible: the same release gives a
  byte-identical tarball. Keep it that way (fixed owner, mode, mtime and
  file order in `extensions/*/build.sh`); the content hash depends on it.

@AGENTS.md
