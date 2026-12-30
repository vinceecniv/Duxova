# Testing

Unit tests of the snapshot and `duxova` tools run in every package build.

```sh
tests/run.sh live      # boot the ISO, screenshots in out/shots
tests/run.sh install   # unattended install to a virtual disk, then boot it
```

Both use KVM inside the builder container.
