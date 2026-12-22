# Copper Creek Territory (RedM, VORP)

Server files for Copper Creek Territory. Players' data, passwords and keys are **not** here.

## Updating the server computer
1. Put `UPDATE_SERVER.bat` in the server folder (next to `START_SERVER.bat`).
2. Double-click it. It:
   - saves a copy of the whole database first (`backups\updates`),
   - downloads the changed files,
   - adds any new items or tables an update needs (never deletes anything),
   - offers to restart the server (players are sent off first so they save).

Never touched by an update: the database contents (inventories, buildings, animals, money), `server-data\secrets.cfg`,
`server-data\local.cfg` (this computer's ports and admins), `txData` (the panel), saved data files, `backups`, `artifacts`.

If a server file was changed by hand on that computer, a copy is kept in `backups\updates\files_before_update_<date>`
before it is replaced.

## New computer
Install MariaDB 11.6+, copy the server folder, run `SETUP_DATABASE.bat` (needs `copper_creek_database.sql` made with
`SAVE_DATABASE.bat` on the old computer), then `START_SERVER.bat`.

## Database changes
`updates/sql/*.sql` run once each, in order, on every server. They may only add (see `updates/README.md`).
