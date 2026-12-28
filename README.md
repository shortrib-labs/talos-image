# talos-image

Custom Talos images for the Shortrib lab, built with Talos's imager on
Concourse (`concourse.shortrib.dev`).

- `profiles/`: imager profiles, layered on the imager's built-in profiles.
- `tasks/imager.yml`: a Concourse task that runs the imager against one
  profile. It runs unprivileged.
- `extensions/`: our own system extensions. Today that's
  `harbor-credential-provider`, the kubelet credential provider for zot pulls.
- `docs/spike-imager-on-concourse.md`: the spike that showed this works, and
  its caveats.

## Running a build by hand

```sh
# a static busybox: the imager image has no shell
# (bin/busybox is a hard link to bin/[ in that image, so extract both)
mkdir -p tools && crane export --platform linux/amd64 busybox:1.37.0-musl - \
  | tar -x -C tools --strip-components=1 'bin/[' bin/busybox && rm 'tools/['

# optional: our extension
mkdir -p extensions-out
extensions/harbor-credential-provider/build.sh extensions-out/harbor-credential-provider.tar

PROFILE=profiles/openstack-amd64-hcp.yaml fly -t shortrib execute \
  -c tasks/imager.yml -i source=. -i tools=tools \
  -i extensions=extensions-out -o out=out
```
