# Spike: Talos imager on Concourse (2026-12-28)

> The commands below use the spike's layout. Since then `tasks/imager.yml`
> has become `ci/tasks/build-disk-image.yml`, and the hand-pinned
> `profiles/openstack-amd64-hcp.yaml` has become a template the pipeline
> renders per Talos version (`profiles/openstack-amd64-hcp.yaml.tmpl`). See the README.

## Answer

**Yes, with caveats.** A Concourse task on `concourse.shortrib.dev` builds a
Talos v1.13.7 `openstack` raw disk image with Talos's imager, including a
system extension we built ourselves. It doesn't need `--privileged`.

The risk we expected didn't come up. The v1.13 imager doesn't use loop
devices for disk images. It formats the EFI partition as a plain file
(`mkfs.vfat` on `EFI.img`) and copies it into the raw disk. The task saw no
`/dev/loop*` either way, and both privileged and unprivileged runs
succeeded.

Caveats:

- **The imager image has no shell.** Concourse runs `run.path` directly and
  can't feed a task stdin, and the imager reads a full profile only from
  stdin (`imager -`). The task brings in a static busybox as the `tools`
  input to pipe the profile in. A pipeline can get one with a
  `registry-image` resource on `busybox:*-musl`.
- **No `schematic` virtual extension.** Factory images carry a fourth,
  synthetic extension recording the schematic ID. Ours don't, so nodes
  booted from them report no schematic. Upgrades have to use our own
  installer image, not a Factory installer URL. A Factory installer would
  drop our extension anyway.
- **Not byte-reproducible.** Two builds of the same profile differ in the
  squashfs metadata. The files inside them, the kernel and the command line
  are identical.
- **The bootloader needs an explicit setting.** The imager's built-in
  `openstack` profile defaults to dual-boot. Schematic `5f2e4b06…` pins
  `sd-boot`, so the profiles set `output.imageOptions.bootloader: sd-boot`.
  That's what makes them match the Factory layout.

Nothing here has been booted yet.

## Setup

- Concourse 8.3.4, workers `concourse-worker-0/1` (pods). `fly` came from
  `https://concourse.shortrib.dev/api/v1/cli`.
- The imager is `ghcr.io/siderolabs/imager:v1.13.7`
  (`sha256:bfdeb23e…74545bb`). It pulls anonymously from ghcr.
- The extensions are pinned by digest from the `image-digests` file in
  `ghcr.io/siderolabs/extensions:v1.13.7`: gvisor `20260706.0`, iscsi-tools
  `v0.2.0` and spin `v0.25.1`.
- Profiles in `profiles/` build on the imager's built-in profiles
  (`baseProfileName`). The imager merges them in `handleProf`.

## Step outcomes

### 1. Local baseline: skipped

There's no Docker daemon on the workstation. Step 5 compares against the
Factory image instead.

### 2. Installer, unprivileged: success

```
fly -t shortrib execute -c tasks/imager.yml \
  -i source=. -i tools=<dir with static busybox> -o out=./out
```

```
--- /dev as the task sees it
(no loop devices)
    NAME          VERSION      AUTHOR
    gvisor        20260706.0   Sidero Labs
    iscsi-tools   v0.2.0       Sidero Labs
    spin          v0.25.1      Sven Pfennig
initramfs ready
UKI ready
installer container image ready
output asset path: /tmp/build/b1dda4c3/out/installer-amd64.tar
succeeded
```

The output was `installer-amd64.tar` (215 MB, an image tarball). The
installer's command line says `talos.platform=metal`, which is normal for
installers.

### 3. `openstack` disk image: success, privileged and unprivileged

```
PROFILE=profiles/openstack-amd64.yaml fly -t shortrib execute --privileged \
  -c tasks/imager.yml -i source=. -i tools=<busybox dir> -o out=./out
```

```
--- /dev as the task sees it
(no loop devices)
kernel command line: talos.platform=openstack console=tty1 console=ttyS0 net.ifnames=0 ...
    creating raw disk of size 2.4 GB
    created EFI (C12A7328-F81F-11D2-BA4B-00A0C93EC93B) size 2203058176 bytes
    created META (0FC63DAF-8483-4772-8E79-3D69D8477DE4) size 1048576 bytes
    formatting the partition "/tmp/imager.../image/EFI.img" as "vfat" with label "EFI"
disk image ready
compression done: /tmp/build/b1dda4c3/out/openstack-amd64.raw.zst
succeeded
```

The same command without `--privileged` also succeeded, with the same
partition layout, kernel and command line. No loop-device workarounds were
needed, so I tried none.

### 4. Our extension: success, unprivileged

The `extensions/harbor-credential-provider/build.sh` script:

- downloads the v0.3.0 `harbor-credential-provider-linux-amd64` release
  asset;
- checks it against the release's `SHA256SUMS`;
- writes a flat tar containing `manifest.yaml` and
  `rootfs/usr/local/lib/kubelet/credentialproviders/harbor-credential-provider`
  (mode 0755, owned by root).

`/usr/local` is in Talos v1.13.7's extension `AllowedPaths`. The tarball
comes in as the `extensions` input, and
`profiles/openstack-amd64-hcp.yaml` references it with `tarballPath`.
Nothing is pushed to a registry.

```
PROFILE=profiles/openstack-amd64-hcp.yaml fly -t shortrib execute \
  -c tasks/imager.yml -i source=. -i tools=<busybox dir> \
  -i extensions=<dir with harbor-credential-provider.tar> -o out=./out
```

```
    NAME                         VERSION      AUTHOR
    gvisor                       20260706.0   Sidero Labs
    iscsi-tools                  v0.2.0       Sidero Labs
    spin                         v0.25.1      Sven Pfennig
    harbor-credential-provider   v0.3.0       Shortrib Labs
disk image ready
succeeded
```

`tarballPath` wants the extension's own file tree as a tar, not a container
image tarball. My first try used a `crane append -o` image tarball and
failed with `error loading extension 3: unexpected file "<digest>.tar.gz"`.

### 5. Inspecting the output

I unpacked each image without root. `mtools` reads the EFI partition at
offset 1 MiB, a small PE parser splits the UKI's sections, and
`cpio`/`unsquashfs` open the extensions archive appended to the initrd.

Ours compared with the Factory image for schematic `5f2e4b06…`:

| | ours | Factory |
|---|---|---|
| `.raw.zst` size | 186,195,407 | 186,226,508 |
| GPT | EFI 2.1G + META 1M | identical |
| EFI files | `EFI/boot/BOOTX64.efi`, `EFI/Linux/Talos-v1.13.7.efi`, `loader/loader.conf` | identical |
| UKI `.linux`, `.cmdline`, `.osrel`, `.uname` | | byte-identical |
| `.initrd` | base `initramfs.xz` + 3 extensions | same + `schematic` virtual extension (568 bytes larger) |
| extension contents (tree, modes, sizes, file bytes) | | identical for all 3 |

The `-hcp` image carries a fourth squashfs. Its
`/usr/local/lib/kubelet/credentialproviders/harbor-credential-provider` is
mode 0755, owned by root, and has sha256
`4f80bf398bf8854711daf0e23d765754d201b3d3d4e3b6d0193d50577b76aed6`, the
same as the verified release asset. The `.raw.zst` is 188,864,330 bytes.

## What this means for the pipeline

- It can live on our Concourse, on the existing pod workers, without
  privileged tasks. We don't need a VM worker or a GitHub Actions fallback.
- Next to settle:
  - where the extension and installer images get published (an OCI
    extension image in zot would replace `tarballPath`);
  - uploading the `.raw` (decompressed) to Prism, which replaces
    `terraform/nutanix-images`;
  - whether to bake gerbil's `credentialProviderConfig` into the machine
    config separately. The image only supplies the binary.
- Still to verify by hand: boot the `-hcp` image on CAPX and confirm the
  kubelet starts with `credentialProviderConfig` set.
