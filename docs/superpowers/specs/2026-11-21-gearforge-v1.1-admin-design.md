# GearForge v1.1: admin area, invites, and paging through gear (design)

- Date: 2026-11-21
- Status: **approved by Shawn, 2026-11-21**
- Repository copy: private details removed (the planning copy lives outside the repository). The build plan is `ralphloop/task.md`, Tasks 9 to 13, and the calls it makes beyond this spec are in `docs/superpowers/reviews/2026-11-21-architect-decisions.md`.
- Builds on: `docs/superpowers/specs/2026-11-15-gearforge-design.md` (v1, built and merged; QC in progress, PR #14). Everything there still holds unless this file says otherwise.
- **Changed after approval (Shawn, 2026-11-24; decisions file D2):** "uses Campsites" is dropped from v1.1 entirely: `gear.admin_users()` lists GearForge users only (no `uses_gear` or `uses_campsites` column), and the report has no Campsites figure. Revisit at the shared-project deploy. Where sections 3, 4 and 6 below mention Campsites, this note wins. Further calls made while planning are in the decisions file.
- Built by: GearForge's loop. The plan is a new iteration appended to `ralphloop/task.md` (Task 9 onward), with the same architect → adversary → Shawn flow.
- Requests: Shawn, 2026-11-21, during v1 QC.

## 1. What and why

Shawn is about to invite beta testers. He needs to let people in, see who is using GearForge and how much, and fix the vocabulary when a tester needs a gear type that's missing. QC also turned up one usability request: paging from one gear item to the next.

## 2. Goals, non-goals, anti-goals

**Goals**
- **Invites:** an admin creates an invite link. During the beta, only people with an invite (or an admin) can finish first-time setup.
- **Users:** an admin sees every user with the apps they use, their counts and activity dates. An admin can make someone an admin, remove admin, and suspend or unsuspend someone in GearForge.
- **Report:** an admin sees totals and a per-user grid of counts and activity.
- **Gear types:** an admin adds and renames gear types.
- **Paging:** on a gear item's page, Previous and Next buttons step through the gear list.

**Non-goals (later)**
- Anything that needs Supabase's service role: deleting accounts, banning at the login level, and emailed invites (they wait on D9, SMTP).
- Choosing or creating fields for a new type: new types get the standard four fields.
- Seeing the contents of anyone's gear, kits or trips.

**Anti-goals**
- **Service role in the browser, or a function that skips its admin check.** Every admin function checks `forge_private.is_app_admin()` first.
- **An admin reading users' gear.** The admin sees counts and dates only (section 3, privacy).
- **Gear words in ForgeDB, or a ForgeDB file edited.** Everything here lives in `gear` (ADR 0002).

## 3. Decisions

### Made by Shawn (2026-11-21)

| Topic | Decision |
|---|---|
| Service role | Build only what works without it. Delete, login-level ban and emailed invites come later. |
| Invites | Shawn needs a simple invite method. |
| Users and apps | A person can use Campsites **and** GearForge; the user list shows which. |
| Report layout | "Logical manner": the planner's call (section 6). |
| Admin can | Add gear types, manage users (everything but delete), see the report. |
| Paging | Previous and Next on a gear item's page, through all of the gear. |

### The planner's calls, for Shawn to check

| Topic | Call | Consequence |
|---|---|---|
| Invite method | **A one-time invite link** the admin copies and sends by their own email or text. No email is sent by GearForge. | It works without SMTP or the service role. Each link is single-use and can be revoked. |
| Beta gate | First-time setup requires a valid invite, unless the person is an admin. Users who already finished setup are unaffected. | Someone can still create a login (sign-up is open project-wide, Campsites uses it), but can't get into GearForge without an invite. |
| Which apps a person uses | **Derived, not stored.** GearForge = has a `gear.profile_setting` row. Campsites = has a row in Campsites' user table (checked only if that table exists; locally it doesn't). | No new table to keep in sync. A shared membership table can come with a third app. |
| Suspend | A `gear.profile_setting.is_suspended` flag. A suspended person sees "Your access to GearForge is paused" and nothing else. GearForge's own functions refuse them. Their data stays. | It only pauses GearForge. Through the raw API, their own rows (only theirs) stay reachable by ForgeDB's rules, which is harmless. Login-level ban is later. |
| Admin limits | An admin can't remove their own admin flag or suspend themselves, and the last admin can't be removed. | No lock-out. |
| Privacy | The admin sees: email, display name, apps, admin and suspended flags, created and last sign-in dates, counts (items, kits, trips), last change. **Never** item, kit or trip names or contents. | Matches the "privacy-first" concept. The beta invite text says what the admin can see. |
| New types | Name in, key derived from the name (`Bear canister` → `bear_canister`). The standard four fields (weight, brand, model, consumable). Rename changes the name, never the key. No delete. | Simple. Choosing fields is later. |
| Paging order | The same order and filter as the gear list the person came from (type chip, search, show archived), carried in the link. Opened directly, it pages all active gear by name. No wrap-around: Previous is disabled on the first item, Next on the last. "3 of 27" is shown between them. | Predictable. |

## 4. Schema (all in `gear`; migrations after `20261117000400`)

**`gear.profile_setting`** gains `is_suspended boolean not null default false`. It isn't in any client grant: only the admin function changes it.

**`gear.invite`**

| Column | Notes |
|---|---|
| `id` | identity |
| `code` | `text unique not null`, 22 random URL-safe characters from `gen_random_bytes` |
| `note` | `text`: who it's for, as the admin wrote it, for example "Dave, paddling club" |
| `created_by` | → `public.profile`, set null on delete |
| `created_at` | |
| `used_by` | → `public.profile`, set null on delete; null until used |
| `used_at` | |
| `revoked_at` | |

- RLS on, with no client grants at all. Only the functions below read or write it.

**Functions.** Each is `security definer` with `search_path = ''`. Admin functions first check `forge_private.is_app_admin()` and raise `42501` if it fails. `execute` goes to `authenticated` only.
- `gear.admin_create_invite(p_note text) returns text` (the code)
- `gear.admin_list_invites() returns table (...)`: pending, used and revoked; no code shown once used
- `gear.admin_revoke_invite(p_invite_id int)`
- `gear.redeem_invite(p_code text) returns void`: for the signed-in caller during setup. It checks the code is unused and not revoked, marks it used, and creates their `profile_setting` row. Admins may set up without a code.
- `gear.admin_users() returns table (profile_id, email, display_name, uses_gear, uses_campsites, is_admin, is_suspended, created_at, last_sign_in_at, item_count, kit_count, trip_count, last_change_at)`
- `gear.admin_set_admin(p_profile_id uuid, p_is_admin boolean)`, with the self and last-admin guards
- `gear.admin_set_suspended(p_profile_id uuid, p_is_suspended boolean)`, with the self guard
- `gear.admin_report() returns table (...)`: section 6
- `gear.admin_add_type(p_name text) returns text` (the key) and `gear.admin_rename_type(p_key text, p_name text)`. The new type gets the four standard fields in `type_trait`.

**The setup change.** The direct client insert into `gear.profile_setting` (v1 Task 3's grant and policy) is replaced. A new migration revokes the insert grant and drops the insert policy, and setup calls `gear.redeem_invite`. The v1 migration file is not edited.

## 5. Screens

- **Nav:** an **Admin** link, shown only when `forge.is_current_user_admin()` is true. Every `/admin` route also checks it, and the functions check again on the server.
- **`/admin`:** the report (section 6), with links to the three pages below.
- **`/admin/users`:** the user table, with Make admin / Remove admin and Suspend / Unsuspend. Each change asks for confirmation (ConfirmDialog).
- **`/admin/invites`:** a New invite form (a note). The link appears with a Copy button. Below it, a table of invites with their status and a Revoke button for pending ones.
- **`/admin/types`:** the types table (name, key, items using it), Add type and Rename.
- **Sign-up and setup:** `/sign-up?invite=<code>` keeps the code through sign-up into setup. Setup without a valid code shows "GearForge is invite-only during the beta. Ask the person who invited you for a new link."
- **Suspended:** every signed-in page shows the paused message instead.
- **Gear item page:** "← Previous · 3 of 27 · Next →" above the form.

## 6. The report ("logical manner": the planner's call)

1. **Totals, at the top:** people using GearForge, of whom active in the last 7 and 30 days (by last sign-in), suspended and admins; invites pending and used; items, kits and trips across everyone; people using Campsites too.
2. **The per-person grid:** one row per GearForge user, sorted by last activity. Columns: name and email, joined, last sign-in, items, kits, trips, last change, admin, suspended.

Activity means last sign-in from Auth, plus the newest `updated_at` or `created_at` across that person's items and lists. Nothing else is tracked: there are no page-view logs.

## 7. Tests

**pgTAP:**
- every admin function refuses non-admins and `anon` (`42501`);
- the self and last-admin guards;
- an invite is single-use, revoked invites fail, and a bad code fails;
- setup without an invite fails for a non-admin and works for an admin;
- suspended users are refused by `gear` functions;
- the report and user counts match a fixture;
- **no admin function returns any item, kit or trip name** (checked on the result columns);
- new types get the four fields; rename keeps the key.

**Browser checks** (as in v1): the admin pages as admin; their absence and a redirect for Pat; the invite round trip (create, sign up through the link, set up); the paging order with a filter.

## 8. Out of scope (later)

Delete, login-level ban, emailed invites (D9), choosing fields for new types, page-view analytics, and the hosted deploy itself.

## 9. Done means

- The loop builds it, with every task `RATIFIED`.
- Every row of section 7 has a test.
- Shawn invites one test person end to end on the review app.
