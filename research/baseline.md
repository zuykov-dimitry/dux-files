# Baseline: dfiles listing on a gvfs smb mount

Machine: Arch Linux, gvfs 1.62.0 (smb backend, readdirplus2 available),
smbclient 4.25.1, dfiles 2.1.0. Share mounted via gvfsd-smb through
Nautilus; read-only credentials. Paths anonymized.

One caveat about the server: single-file attribute queries are slow.
`gio info` on one file over the mount takes 4.6 s, and a FUSE lookup of
a non-existent name costs ~2 s. Directory queries are fast. This
amplifies every per-entry round trip below.

## Method

`research/measure.sh <dir> [reps]` starts `dfiles daemon`, then times
`ipc files.list` per directory. GIO comparison: `gio list` with and
without attributes.

## Results (master, before the fix)

| dir | entries | dfiles files.list | gio names | gio full attrs |
|---|---|---|---|---|
| A | 27 | 0.44-0.65 s | 0.19 s | - |
| B | 100 | 21-26 s | 0.22 s | 0.19 s |
| C | 311 | 106-108 s | 0.22 s | 0.22 s |

Repeats are not faster: gvfsd-smb caches nothing, and each entry costs
~2 FUSE round trips (lstat + open/read for text mime sniffing), ~4-5
SMB round trips total. The server answers directory queries quickly,
single-file attribute queries slowly (see caveat), and gvfsd-smb serves
one job at a time (max_threads=1, gvfsdaemon.c).

## After the fix (gvfs D-Bus enumerate)

| dir | entries | files.watch |
|---|---|---|
| A | 27 | 0.28 s |
| B | 100 | 0.22-0.47 s |
| C | 311 | 0.47-1.09 s |

gio list with full attributes stays at 0.19-0.24 s regardless of size;
the patched dfiles is on par.
