# GearForge: people waiting for an invite (design)

- Date: 2026-12-28
- Status: approved by the Codex gate, 2026-12-28. This is Part A of a wider spec, "Who uses which app"; Part B (a shared record of which apps a person uses) gets its own plan.
- Builds on `2026-11-21-gearforge-v1.1-admin-design.md` (the admin area).

## 1. The problem

Someone who signs up on Gear without an invite confirms their email, signs in, and stops at "Invite only". `gear.admin_users()` starts from `gear.profile_setting`, which only `gear.redeem_invite()` creates, so no admin can see them. The shared sign-up makes a login look the same whichever app it came from.

## 2. Goal and out of scope

**Goal:** a Gear admin sees everyone who has opened Gear signed in but hasn't finished setup.

**Out of scope:** recording which apps a person uses (Part B); creating or emailing an invite from the list; who may sign up; the invite rule; people who never confirmed their email or never signed in.

## 3. Design

**Signal, already stored:** Gear calls `forge.ensure_profile()` on every signed-in load, before the invite check. It creates `forge.profile_setting`, and only Gear calls it. "Waiting" means a `forge.profile_setting` row, no `gear.profile_setting` row, and not an app admin (an admin who used Start over has no settings row either, and needs no invite).

**Database:** a new function, `gear.admin_waiting_people()`, returning `profile_id uuid, email text, display_name text, signed_up_at timestamptz, first_opened_at timestamptz, last_sign_in_at timestamptz`. `first_opened_at` is `forge.profile_setting.created_at`. Newest first, then `profile_id`. It has the same guards and grants as `gear.admin_users()`: security definer, empty `search_path`, app admins only, suspended callers refused (both `42501`), execute for `authenticated` only.

These people are not added to `gear.admin_users()`: `gear.admin_report()` counts that function's rows, so its totals would change, and the page would show them as ordinary users with a Suspend button that fails.

**Page:** on Admin, Users, a "Waiting for an invite" section above the table: person, signed up, first opened Gear, last sign-in, one line saying what to do, and a link to Invites. Hidden when empty. If it fails to load it shows its own error and the user list still works. No Make admin or Suspend buttons.

**Tests:** a waiting person is listed; someone set up is not; an admin after Start over is not; someone who never opened Gear is not; using an invite moves the person to the main list; a non-admin, `anon` and a suspended admin are refused; `admin_report()` is unchanged by a waiting person; `01800` lists the new function and its columns.

## 4. Privacy

An admin already sees the email, name and dates of everyone who uses Gear, and now sees the same for people waiting. Nothing shows what anyone has. Ordinary users see nothing new.

## 5. Order

The migration goes live first, then the page: a merge of the page puts it on the live site, where it calls the new function.

**Undo:** revert the page, then drop the function in a new migration. Nothing existing is altered.
