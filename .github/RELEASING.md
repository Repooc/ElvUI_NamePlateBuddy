# Build and release setup

## Development commit messages

Branch builds use the addon-owned `.github/scripts/announce_commits.py` sender
with the existing `DISCORD_COMMITS_WEBHOOK` secret. These are ordinary webhook
messages: they are never published or crossposted and need no announcement bot.
Release publishing remains controlled by the separate release workflow.

`DISCORD_COMMITS_FORMAT` is a repository variable: `v2` (default) or `embed`.
Components V2 uses a branded container with addon/branch information, linked
commit titles, authors, short body excerpts, compare/build links, and a community
banner on the final part. Both formats use the same commit groups. All pushed
commit entries are included, including internal commits; long text is shortened
with links to full commits. The sender splits at five commits or the text budget,
whichever comes first, so large pushes do not exceed Discord's message limits.

HTTP failures fail the notification step. Rate-limit responses receive bounded
retries using Discord's retry delay; uncertain sends are not automatically retried.
Successful message IDs appear in logs and the Actions step summary. After a
partial failure, inspect Discord and resume using the original push event and
`--start-part N` from the error. Rerunning the whole job can duplicate earlier parts.
No automatic format fallback resends an uncertain message.

Run `python .github/scripts/test_announce_commits.py` for offline payload and
mocked-delivery tests. To preview payload JSON without secrets or network calls:

```sh
python .github/scripts/announce_commits.py --event push-event.json --addon-name "NamePlate Buddy" --dry-run
```

Add `--format embed` to inspect the alternate layout. Tests and dry runs never
send messages. Live webhook rendering still requires an actual branch build.
