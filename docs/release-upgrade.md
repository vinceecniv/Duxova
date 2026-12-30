# A new Fedora release

Duxova carries the number of the Fedora it is built on. The number comes from the builder image, the
first line of `build/Containerfile`; packages, installer and ISO follow.

1. Check that every repository in `packages/duxova/tools/repos` has packages for the new release.
2. Raise the number in `build/Containerfile`, build, run the tests, publish packages and ISO.
3. Only then can installed systems follow: `dnf system-upgrade download --releasever=<n>`.

`duxova-release` requires `fedora-repos` of its own release. So dnf refuses the step to a Fedora for
which there is no Duxova yet, instead of leaving a system that is half of each. That does need a signed
package repository of our own, which does not exist yet: without it no installed system gets updates of
the Duxova packages, and none can go to the next release.

Settings > About reads `/etc/os-release` each time and shows the new number after the upgrade.

## Starting with Copr, once

1. Make a Fedora account, log in at copr.fedorainfracloud.org and put the text of its API page in `~/.config/copr`.
2. `copr/setup.sh <owner>/duxova` makes the project and writes `duxova.repo`. Commit that file.
3. `copr/publish.sh <owner>/duxova` builds the packages there. From then on they and their sources are public.
4. Build the ISO again: installations from an ISO without `duxova.repo` get no updates.
