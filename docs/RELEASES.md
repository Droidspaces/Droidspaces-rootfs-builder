# Releases

GitHub Actions builds every image, publishes them together, and updates the list the app shows.

## The build

[build-rootfs-releases.yml](../.github/workflows/build-rootfs-releases.yml) runs:

- on every push to `main`, also one that changes only these pages,
- every Sunday at 00:00 UTC, so the packages in the images stay fresh,
- by hand, from the repository's **Actions** tab.

It then:

1. checks the labels of all templates,
2. builds them side by side, each on the runner its architecture has in [archs.json](../archs.json),
3. publishes one release with every `.tar.xz`, named after the time, such as `v20261230-190331`,
4. writes `rootfs.json` again and commits it to `main`.

One image that fails stops the others, and there is no release. The app keeps offering the last one.

> [!WARNING]
> Run it by hand on `main` only. On another branch it publishes that branch's images as the newest release, and pushes the
> branch's commits to `main`. To try a branch, [build it on your computer](BUILDING.md#build-one).

## rootfs.json

The app's **Repository** list is [this file](../rootfs.json) on `main`. The build writes it from the
templates' labels and the files of the latest release, so never edit it by hand. An entry has:

- **From the labels:** `name`, `distro`, `description`, `author`, and any label of your own.
- **From the release:** `architecture`, `file` (the template's name), `download_url`, `sha256`, `size_bytes`,
  `version` and `build_date`.

To write it again without a build, when the file itself went wrong: **Actions**, **Build and Release
Droidspaces RootFS**, **Run workflow**, and tick **Only regenerate rootfs.json from the latest release**. It
fails while a template has no file in the latest release, as a new one does.

## The cleanup

[cleanup-old-assets.yml](../.github/workflows/cleanup-old-assets.yml) runs every Sunday too, and by hand. It
deletes releases, tags and workflow runs that are 7 days old or older. The latest release always stays.

---

Previous: [Adding an image](BUILDING.md)
