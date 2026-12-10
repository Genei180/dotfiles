# Media ripper pipeline

The ripper host runs this pipeline:

```text
optical disc -> FreeMKV Library -> HandBrake -> Jellyfin movies library
```

## Dashboard and logs

- FreeMKV Library dashboard: `http://ripper:8080`
- Jellyfin: `http://ripper:8096`
- FreeMKV persistent state, dashboard configuration and server logs:
  `/var/lib/media-ripper/freemkv/config`
  - FreeMKV writes its human-readable logs below `logs/autorip.log.*`.
  - Its JSON event stream is `logs/autorip.jsonl`.
- HandBrake hand-off logs: `/var/lib/media-ripper/freemkv/logs/handbrake`
- Failed HandBrake source MKVs: `/var/lib/media-ripper/incoming/freemkv/failed`

FreeMKV's web Settings page configures all runtime options. Keep its output
folder as `/output`, which is mapped to
`/var/lib/media-ripper/incoming/freemkv/output`; the Nix-managed HandBrake
worker consumes completed MKVs from there.

## HandBrake profiles

- SD video (height <= 576): DVD/x265 RF 18, decomb, 384 kb/s AAC.
- HD/UHD video: Blu-ray/x265 10-bit RF 17, 512 kb/s AAC.

Successful transcodes are moved into `/var/lib/media-ripper/movies`, which
Jellyfin already reads. The original FreeMKV MKV is removed only after a
successful move of the HandBrake result.

## Blu-ray and UHD keys

DVD CSS support needs no separate setup. FreeMKV requires a locally supplied
`keydb.cfg` for Blu-ray/UHD discs that require AACS keys. Do not commit or
download a public key database through this repository. Place any lawfully
obtained configuration in the persistent FreeMKV config directory and manage
its path from FreeMKV's Settings page.
