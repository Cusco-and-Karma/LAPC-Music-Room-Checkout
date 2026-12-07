# Room Reservations — LA Pierce College, Music

Room scheduling for the music department. The weekly master schedule comes from
the department's Class Schedule spreadsheet; on top of it, staff mark rooms out
for date ranges and record lessons that were moved or cancelled.

Anyone with the link can view. Editing requires signing in with the shared
department account.

- **Site:** static, hosted on GitHub Pages
- **Data:** Supabase (free tier) — checkouts, changes, live sync, and the editor login

---

## Setup

Roughly fifteen minutes, once.

### 1. Create the Supabase project

1. Sign up at [supabase.com](https://supabase.com) and create a project.
   Any region near Los Angeles is fine. Save the database password it gives you.
2. Open **SQL Editor**, paste in all of [`schema.sql`](schema.sql), and run it.
   That creates the two tables and the access rules.

### 2. Create the shared editor account

1. Go to **Authentication → Users → Add user**.
2. Use a department address rather than a personal one, so it outlives whoever
   set it up — something like `music-scheduler@piercecollege.edu`.
3. Set a password and tick **Auto Confirm User** so it works immediately.
4. Under **Authentication → Sign In / Providers**, turn **off** "Allow new users
   to sign up". Without this, anyone could register themselves an editor account.

That single account is what both editors use.

### 3. Point the site at the project

In Supabase, open **Project Settings → API** and copy the **Project URL** and
the **anon public** key into [`config.js`](config.js).

Both values belong in the repository. The anon key is a public identifier, not a
secret — it can only do what the policies in `schema.sql` permit, which is
read-only until someone signs in. The database password and the `service_role`
key are the real secrets: never put those in this repo.

### 4. Publish

Push to `main`, then in the repository go to **Settings → Pages** and set the
source to **Deploy from a branch**, branch `main`, folder `/ (root)`.

The site is at **https://cusco-and-karma.github.io/LAPC-Music-Room-Checkout/**

Renaming the repository moves that URL, and GitHub does **not** redirect old
Pages addresses — the previous one returns 404. Re-share the link if you
rename it again.

---

## Running it

**Viewing.** Open the link. Nothing to sign into.

**Editing.** Click **Sign in to edit** and use the shared account. Browsers stay
signed in for weeks. The badge reads *Can edit* and **+ Check out rooms**
appears.

**Finding a free room.** *Find a room* answers "what's open Thursdays from 2:15
to 3:30?" — give it a time, the weekdays, and a date range, and it lists the
rooms free on every matching date, the ones free on only some (with what's in
the way and how often), and the ones never free. Clicking a result jumps to that
date so you can see the conflict. Editors get a button straight through to the
checkout form with the search already filled in. Hidden rooms are still
searched, since hiding is only about your own view.

**Reserving rooms.** The quickest way is to click the calendar itself, as in
Outlook: hovering over empty space in Day or Week view shows a dashed preview of
the hour you would book, starting at the quarter-hour under the pointer, and
clicking opens the form with that room, day and time already filled in. Clicking
a grid line means that time. The folded practice-room column leaves the room for
you to pick, since it stands for nine. Month view clicks still open the day.

Or use *+ Reserve a Room* → pick rooms, a category, a date
range, a time range, and optionally specific weekdays. **Leaving the weekdays blank books
every day, weekends included** — the form says how many dates that is before you
save, and warns when a long range has no weekdays picked. Tick **All day** to hold the room for
the whole day instead of naming times — it fills the room's column and counts as
busy at any hour, so the room finder and the overlap warning both treat it as
taken. The category sets the
block's colour and lets people filter by it: class, AMP lesson, accompanist,
tutoring, office hours, Encore, event, rehearsal, other, or blocked. Choosing **Class**
adds a course number field (`MUSIC 216-3`), shown on the block and found by the
search box just like a spreadsheet class — useful for a makeup session or a
section added mid-term. Reservations live in the database, so a class booked
here survives a new term's import. Overlaps with existing classes are
listed before saving; they don't block the checkout, they just warn.

**Changing a lesson.** Click any block to edit it: name, instructor, room, time
and note are all editable, or cancel it outright. A cancelled block leaves the
grid entirely — the room is free, so it should look free — and stays in
*Changes*, struck through, where a cancelled reservation can be restored. A
moved or renamed lesson simply shows at its new time with no marker; what it
was before is in *Changes* and in the block's own panel. A repeating block asks what the change applies to, the
way Outlook does:

| | |
|---|---|
| **This date** | just this one occurrence |
| **This and later** | this date through the end of the series |
| **Every date** | the whole series |

**Changing the day.** With *This date* selected the panel offers a date
picker; with *This and later* or *Every date* it offers the days of the week, so
a Wednesday lesson can become a Thursday one from a given week on. With *This
and later*, a **Starting** date appears once you change the days; it defaults to
the new day in the same week as the lesson you clicked, so moving Wednesday the
21st to Mondays starts on Monday the 19th, and it can be set earlier or later.
The old pattern stops wherever the new one begins. As you change
the day, time or room, the panel checks whether that room is free and lists any
overlaps. Moving a spreadsheet class books its new days as a reservation and
stands the old dates down; those show in *Changes* as **Moved**, not as
cancellations. Moving a reservation simply rewrites it, or splits it in two for
*This and later*.

The panel says how many dates are affected and which weekdays before you
commit, and anything touching more than one date asks to confirm. A class the
spreadsheet lists on two weekdays counts as one series, so cancelling MUSIC
216-3 catches both its Tuesday and Thursday sittings.

Clicking a reservation also offers **Edit reservation**, which reopens the
booking form with everything filled in — name, category, who reserved it, rooms,
dates, weekdays, all-day and times — and saves back to the same record.

Editing a **reservation** across more than one date changes the reservation itself
rather than stamping a pile of per-date exceptions — *This and later* splits it
into two, exactly as Outlook does, leaving earlier dates alone. *Reset* undoes
per-date changes at whatever scope is selected.

**Undo.** Every save shows a note in the bottom corner with an **Undo** button,
and the **Undo** button in the toolbar steps back through your last 20 saves
(⌘Z or Ctrl+Z does the same when you're not typing in a field). Undo puts back
exactly what that save replaced — a series move restores every date it touched,
including any that had already been changed, and removes the reservation it
created. It asks first, and warns if someone has changed those records again
since. The list lives in the browser the save was made from, so it survives a
refresh but isn't shared between computers; for anything older, *Changes* still
has every record, and the nightly backups go back further.

**Pop out.** On a computer, *Pop out* at the top of any panel moves it beside the
calendar instead of over it, so the calendar stays visible and scrollable while
you review or edit. The block you're editing is outlined, and clicking another
block switches the panel to it; if you've typed something you haven't saved, it
asks first. *Pop in* puts it back. The choice is remembered per browser, and on
a phone the panel always covers the screen.

**Changes panel.** Every record layered on top of the master schedule —
nothing is ever dropped from here. Three chips narrow it, and they
combine:

| chip | shows |
|---|---|
| **Reservations** | bookings currently standing |
| **Changes** | lessons moved, renamed or annotated |
| **Cancellations** | cancelled reservations and cancelled lessons |

Each chip carries its count, the heading reports "2 of 6" while filtered, and
*Show all* clears.

**Sort by** orders the list, and works together with the chips:

| sort | order |
|---|---|
| **Date of the event** | the date each booking or change applies to (the default) |
| **When it was changed** | newest edit first, under Today / Yesterday / day headings |
| **Type of change** | Reservations, Changed, Moved, Notes, Cancelled |
| **Category** | Class, AMP lesson, Tutoring… in the legend's order |
| **Room** | grouped by room |
| **Person** | grouped by instructor or whoever booked it |

The two date orders can be flipped (earliest/latest, newest/oldest), each
heading shows how many entries sit under it, and the choice is remembered in
the browser. Every entry also says when it happened, in your own time
zone — "Booked Sep 21, 9:44 am · edited Sep 29, 3:21 pm", "Cancelled Sep 25,
8:48 am". It records *when*, not *who*: everyone signs in with the same shared
account, so there is no way to tell editors apart. Clicking an entry opens that booking — which is how you reach
a cancelled one, since it is no longer drawn on the grid.

**Month view.** *Month* has three modes, because twenty rooms across thirty days
will not fit on a screen and each mode picks a different thing to give up:

| mode | answers |
|---|---|
| **Room** | "when is 3422 free in October?" — one room, every day |
| **Categories** | "what events are on this month?" — all rooms, filtered by the colour keys |
| **Agenda** | everything in the month in order, as a list — the one that prints |

Clicking a day opens it; clicking an agenda row opens that booking. The search
box and colour keys narrow all four. On a phone the grid modes drop the text and
show one coloured bar per booking, so a day still reads as busy or quiet at a
glance; Agenda stays fully readable.

**Searching.** Type a course number (`216-3`), a room, or an instructor into the
search box and the grid narrows to just that — other classes and any room with
no match drop out. A bar above the grid lists each match as a series — days,
time, room, person and the dates it runs — so `216-3` answers "Tue & Thu,
11:10am–12:35pm, 3422, Anthony Wardzinski, Sep 1–Dec 17" without paging through
days. It reads the real schedule, so a lesson moved to another room shows under
the room it's actually in, and reservations are found too. Partial numbers
work: `216` shows all three sections. Clear the box to get everything back.

The calendar goes to the matches. Once you stop typing, if nothing matching is
on screen, Day jumps to the next date with a match, and Week and Month (by
room) switch to the room the match is in. Switching views does the same.
**Previous** / **Next** in the bar (or Enter / Shift+Enter in the search box)
step through the dates, weeks or months that have a match, the drop-down lists
every matching date to jump to, and clicking a series goes to its next date.

**Filtering by type.** The colour keys along the bottom are buttons — click
Event, or Tutoring, or several at once, to show only those. *Cancelled* filters
too. This stacks with the search box.

**On a phone.** The toolbar and colour keys scroll sideways as single rows, the
grid scrolls both ways with the time column and room names pinned, and panels
open as bottom sheets.

**Showing and hiding rooms.** *Rooms* lists every room as a toggle. Switching one
off drops it from the grid — useful for trimming 21 columns down to the handful
you care about. This is a per-person view setting saved in your own browser, not
a change anyone else sees, and it never affects checkouts: a hidden room can
still be booked from the checkout form. The toolbar button shows how many are
hidden. Anyone can use this; no sign-in needed.

**Adding rooms.** *Rooms* lets editors add rooms the spreadsheet doesn't carry —
adjunct offices, a storage room, anything bookable. Enter a number and an
optional label ("3416-B" + "Adjunct Office"). Added rooms sort into place by
number, have no recurring classes, and are available for checkout like any
other. They live in Supabase rather than in `index.html`, so importing a new
term never loses them.

---

## Terms

The calendar holds several terms at once, each with its own dates and weekly
schedule, so it moves from one to the next on its own. They live in
`index.html`, in the `DATA` constant: `terms` lists each term's name and dates
(and an optional note), and every weekly block names its term. A block can
also meet on only part of its term with `from` / `to`.

Currently loaded:

| Term | Dates | What's on the grid |
|---|---|---|
| Fall 2026 | Aug 31 to Dec 20 | Regular classes through Dec 13. Final exams Dec 14 to 18, from the Fall 2026 Final Examination Schedule. AMP lessons, accompanist hours, office hours and Encore continue through Dec 20. |
| Winter 2027 | Jan 4 to Feb 7 | Nothing: no in-person Music classes. The grid says so. |
| Spring 2027 | Feb 8 to Jun 7 | In-person Music classes from the LACCD class search (online, TBA and off-campus sections left out). Combined sections share one block, and a lecture and its lab back to back are one block. |

Outside every term the grid says it is between terms and names the next one.

### Adding a term from the department spreadsheet

```bash
python3 import_schedule.py "2027 - SPRING - LAPC-MUSIC - Class Schedule - Master.xlsx" \
    --term "Spring 2027" --start 2027-02-08 --end 2027-06-07
```

This replaces only the named term's blocks (adding the term if it is new) and
leaves the others alone. `--start` and `--end` are needed for a new term and
optional for one already loaded. Block ids get the term as a prefix so they
never collide across terms.

Re-importing a term gives its blocks new ids, so per-date changes already made
to that term's blocks (a cancelled date, a moved lesson) no longer attach to
anything. Import before people start editing the term, or expect to redo them.

Then commit and push:

```bash
git add -A && git commit -m "Spring 2027 schedule" && git push
```

GitHub Pages redeploys on its own, usually within a minute.

Checkouts live in Supabase, not in these files, so importing never disturbs
them.

The importer expects the spreadsheet's existing layout: one sheet per weekday,
rooms across row 3, five-minute rows from 8:00 in row 4, and colour-coded
blocks. If that layout changes, the importer needs updating too.

## Branding

`assets/` holds the department mark and the icons derived from it:

| file | used for |
|---|---|
| `logo.svg` | the master, as supplied |
| `logo-160.png` | the masthead (shown at 42px, so 4x for sharp screens) |
| `apple-touch-icon.png` | a phone home-screen shortcut |
| `favicon-32.png`, `favicon-16.png` | the browser tab |

The supplied SVG is a raster image in an SVG wrapper — six embedded PNGs and
a set of filters, 322 KB — so the PNGs above were rendered from it once rather
than shipping the SVG to every visitor. Its square canvas is opaque white, and
the mark is a disc, so each PNG is masked to a circle and sits correctly on a
light or dark background.

To regenerate after a logo change, replace `assets/logo.svg` and run:

```bash
qlmanage -t -s 1024 -o . assets/logo.svg     # renders logo.svg.png
python3 - <<'PY'
from PIL import Image, ImageDraw
src = Image.open("logo.svg.png").convert("RGBA"); S = src.size[0]
m = Image.new("L", (S*4, S*4), 0); ImageDraw.Draw(m).ellipse((0,0,S*4-1,S*4-1), fill=255)
src.putalpha(m.resize((S,S), Image.LANCZOS))
for name, size in {"logo-512":512,"apple-touch-icon":180,"logo-160":160,
                   "favicon-32":32,"favicon-16":16}.items():
    src.resize((size,size), Image.LANCZOS).save(f"assets/{name}.png", optimize=True)
PY
```

The brand red is `#FF6C50`. The interface accent is deliberately a different,
quieter colour so it does not compete with the category colours on the grid.

## Version history

Every save is kept as a version in the database, so a mistake can be rolled
back without waiting for a nightly backup. Signed-in editors see a **History**
button in the toolbar.

- Each save is one version, named after what was clicked ("Cancel 3 dates ·
  AMP Lessons"), with the time and the account that made it. Expand a version
  to see every record it touched.
- **Restore** puts all reservations, changes and rooms back exactly as they were
  right after that version. It asks first and says how many later saves will be
  rolled back.
- Nothing is ever erased. The restore itself becomes the newest version, so a
  restore made by mistake is reversed by restoring the version just below it.
- The weekly class schedule compiled into `index.html` is not part of it; that
  is recovered with git, as before.

How it works: `history.sql` adds a `change_log` table and a trigger on
`rooms`, `exceptions` and `reservations` that records every insert, edit and
delete with the record before and after. Because the trigger is in Postgres,
changes made by `restore.py` or in the SQL editor are captured too (they show as
"Change made outside the calendar page"). The page tags each save with a group
id and label in request headers so a multi-date save stays one version.
`restore_to(n)` rolls every record back to its state after change `n`. Only
signed-in editors can read the log or restore, and nobody can edit the log.

**Setup, once:** open the Supabase project, go to **SQL Editor**, paste the
whole of `history.sql`, and run it. It is safe to run again. It also records a
"Starting point" version of everything as it stands, which is the oldest point
you can restore to.

The log grows by one small row per changed record. To trim it after a term:

```sql
delete from public.change_log where changed_at < now() - interval '1 year';
```

Trimming moves the oldest restorable point forward; versions older than what is
left can no longer be restored from the panel (the nightly backups still have
them).

## Nightly backups

A GitHub Action runs every night at about 4am Los Angeles time and saves the
database to `backups/` as an Excel workbook. It needs no secrets: it reads with
the same public key the site uses, which the access rules limit to reading.

- `backups/latest.xlsx` — always the most recent snapshot
- `backups/room-checkout-YYYY-MM-DD.xlsx` — one per day the data actually
  changed, so the history is a list of real versions rather than 365 identical
  files
- the git history of `backups/` is the version log; every restore point is a
  commit you can browse on GitHub

Each workbook has Monday–Friday sheets showing the class schedule as a readable
grid, plus **Checkouts**, **Changes** and **Rooms** — the three data sheets that
a restore actually reads.

To run one now rather than waiting for tonight: **Actions → Daily backup → Run
workflow**.

### Restoring

Preview first. This never writes anything without `--apply`:

```bash
python3 restore.py backups/room-checkout-2026-09-15.xlsx
```

It prints exactly what would change — what gets restored, what gets altered,
and what gets deleted. When it looks right:

```bash
python3 restore.py backups/room-checkout-2026-09-15.xlsx --apply
```

You will be asked to type `restore` to confirm, then to sign in with the shared
department account, since writing requires an editor. The password is not
echoed and is never stored.

Restoring makes the database **match the backup exactly**: anything created
after that backup was taken is deleted. To recover one deleted checkout without
rolling everything back, open the backup, read the row, and re-enter it in the
site by hand.

The class schedule is not part of a restore — it lives in `index.html` and is
recovered with git, or by re-running the importer.

### What is not covered

These backups cover the database. They do not cover the Supabase project
itself: if the project were deleted, you would recreate it with `schema.sql`,
create the editor account again, update `config.js`, and then restore.

## Housekeeping

Cancellations and changes accumulate one row per changed occurrence. It is not a
volume worth worrying about, but if you ever want to clear out old terms:

```sql
delete from public.exceptions   where (data->>'date') < '2027-01-01';
delete from public.reservations where (data->>'dateEnd') < '2027-01-01';
```
