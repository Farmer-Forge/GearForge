# Gear records who uses it, and shows which apps people use (v1.17)

Date: 2026-12-30. Approved by the Codex gate as sections 4.2 and 4.4 of the "who uses which app" design (2026-12-28), one change in section 3 aside. This file is the GearForge part, and it is binding for Tasks 39 and 40.

## 1. Why

Gear and Campsites share one project and one login. Every sign-up makes a `public.profile` row whichever app it came from, so an admin can't see where someone started or what else they use.

ForgeDB v0.3.0 adds `public.profile_app`, one row per person and app with the first time they used it, and one writer, `forge_private.record_app_use()`, which only an app's own functions can run. This is the first use of both.

## 2. Database (Task 39)

- ForgeDB v0.3.0's migration and test, copied byte for byte from its tag.
- **`gear.record_use()`**, returning void: refuses a caller who isn't signed in (`42501`), then records `gear` for `auth.uid()`. It takes no arguments, so a caller can record only themselves and only Gear. `security definer`, empty `search_path`, `execute` for `authenticated` only.
- **Backfill, in the same migration:** one `gear` row for each `forge.profile_setting` row, dated with that row's `created_at`, which is when the person first opened Gear. Safe to run twice.
- **`gear.admin_app_use()`**, returning `profile_id uuid, app text, first_used_at timestamptz` for people who have a `gear` row, each person's rows together and in order of first use (ties: `app`, alphabetical). The same admin check, paused check and grants as the other admin functions.

Opening Gear counts as using it, with or without an invite. Finishing setup stays a separate fact, `gear.profile_setting`, and the waiting list keeps its own signal, so neither depends on this.

## 3. Page (Task 40)

- **Recording:** `loadAccount()` calls `gear.record_use()` after `forge.ensure_profile()` succeeds. Nothing waits for it. It runs on every move to another page, so the app remembers who it last recorded and skips repeats. A failure goes to the console, never blocks a page, and is tried again on the next page.
- **Admin, Users:** both lists show each person's apps in order of first use, and "started in <app>" below when there is more than one. `gear` shows as "Gear" and `campsites` as "Campsites"; a key the page doesn't know shows as itself.
  - The waiting list gets an **Apps** column.
  - The user list shows them under the person ("Apps: Campsites, Gear"), not in a column. **This is the one change from the approved design**, which had a column in both: with an eighth column the dates wrap and the two buttons stack, and every row grows by half.
- If the apps can't be loaded, both lists still work and show a dash. So does a person with nothing recorded.

## 4. Privacy

Admins already see email, name and dates. New to them: that a Gear user also uses Campsites, and since when. Nothing shows what anyone has in either app, and someone who has never opened Gear is not listed. Other users see nothing new.

## 5. Order

A merge to `main` deploys. Task 39 is merged and its migration pushed with the owner's go, together with Campsites' part; Task 40's page is merged after that, with a preview and another go. Before the push, Task 40's page would log an error and show dashes, but nothing would break.

**The gap, accepted:** the backfill runs once, at the push, and nothing calls `record_use()` until Task 40's page is live. Someone who first opens Gear in between has no `gear` row until their next visit, and then gets that later date. If they opened Campsites in between, "started in" can name the wrong app. The gap is kept short (hours or a few days, with a handful of sign-ups), and closing it would need another hosted push. (D220)

## 6. Out of scope

Campsites' own part (its own repo); when someone last used an app; filtering or sorting by app; `public.users`.
