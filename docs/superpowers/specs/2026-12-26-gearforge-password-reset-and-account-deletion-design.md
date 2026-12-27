# GearForge: password reset and account deletion (design)

- Date: 2026-12-26
- Status: Codex gate `APPROVE` (2026-12-26, round 1). Every **(my call)** was accepted.
- Asked for by the owner, 2026-12-26: "write the spec for password reset and account deletion, I have people I will talk into doing some beta testing for me".
- Builds on GearForge `main` `efb74db` and Campsites `main` `f4a7330`. Settles the D10 wording for Gear (`2026-12-17-outdoor-shared-project-stage-a-design.md`, D5).
- Everything marked **(my call)** is the planner's. Default stands unless the owner objects.

## 1. What and why

The owner is about to invite beta testers. Two things a tester can need are missing in Gear: a way back in after forgetting a password, and a way to leave. Checking them turned up two faults that testers would also hit:

1. **Deleting an account leaves its photos behind.** `item-photos` files have no foreign key to the user or the household. Checked 2026-12-26 on a local dev database (in a transaction, rolled back): deleting an `auth.users` row that owns a file succeeds, and the file's row stays. Campsites' delete button is live on the same `auth.users`, so this applies there today.
2. **A Campsites user who signs up in Gear is told to wait for an email that never comes.** The hosted project requires email confirmation (public Auth settings, 2026-12-26: `mailer_autoconfirm: false`). For an email that already has a confirmed account, Supabase returns a stand-in user and sends nothing, to avoid revealing who has an account. `SignUpPage` reads "no session" as "check your email".

## 2. One account for both apps

**Each tester has one Forge Outdoors login, used on both sites.** The design already works this way: one hosted project, one `auth.users`, and an email address can hold only one account. Two users per tester would mean two email addresses each, and would test a setup no real user will have.

What follows from it, and must be said on screen where it matters:
- The password is shared. Resetting it in Gear changes it for Campsites.
- Deleting the account in either app deletes it in both.
- Gear still needs an invite. An existing Campsites user opens the invite link, signs in with their Campsites password, and goes through setup. This works today.

The owner's own second test user is the exception: a plus address (`name+test@…`) gives a separate account whose mail reaches the same inbox, where the mail provider supports it. Gmail does.

## 3. Goals, non-goals, anti-goals

**Goals**
- Someone who forgot their password can set a new one from Gear and end up signed in to Gear.
- Someone can delete their account from Gear, and their photos go too.
- Deleting from Campsites, by the person or by an admin, removes the photos too.
- An existing Campsites user is never left waiting for a confirmation email.

**Non-goals (later)**
- Leaving Gear but keeping Campsites.
- Changing the password or email while signed in to Gear. Campsites' Account page changes the password.
- Exporting data before deletion, a grace period or undo.
- Deleting an account from Gear's admin area. Campsites' admin area can do it.
- Delete buttons on Gear's "Invite only" and "Access paused" pages. Those people can delete from Campsites.
- Sweeping files left by earlier deletions or by items deleted outside the form (D106).
- Shared households. Nobody can join a second person's household yet; section 5 only makes sure nothing of theirs is lost.

**Anti-goals**
- A page that reveals whether an email address has an account.
- Deleting files that belong to a household someone else is in.
- Deleting the account while its photos stay behind without anyone knowing.
- A second, separate delete path in Gear that drifts from Campsites'.

## 4. Password reset (Gear, front end only)

**Forgot password, `/forgot-password`.** Public. Linked from the sign-in form as "Forgot your password?".
- One field, Email, and a "Send reset link" button. A link back to sign-in.
- Calls `resetPasswordForEmail(email, { redirectTo: <origin>/reset-password })`. `redirectTo` is always sent: the project's Site URL is Campsites', so without it the link would open Campsites.
- After any accepted request, the same message: "If that email has a Forge Outdoors account, a link to set a new password is on its way. Check your spam folder too."
- A rate-limit answer (429) says: "Too many tries. Wait a minute, then try again." Any other error is shown as a failure to send, never as success.
- An invite in the address is carried through: on the link to this page, and in `redirectTo`, as sign-up already does with `withInvite()`.

**Set a new password, `/reset-password`.** Public, outside `RequireAuth`, so setup and the paused page can't get in the way.
- Fields: New password, and the same again. At least 6 characters, as on sign-up. A mismatch is caught before anything is sent.
- The page says: "This is your Forge Outdoors password. It changes for Campsites too."
- **Waiting:** a spinner until the session is known.
- **Bad link:** if the address carries an auth error (an expired or used link) or there is no session, it says "This link has expired or was already used" with a "Send a new link" button to `/forgot-password`. The auth error wins even when someone is already signed in, so an expired link never shows the form for another account. supabase-js may clear the address when it starts, so the error has to be read before the client is created.
- **Saved:** `updateUser({ password })`, then home, or `/setup` with the invite if there is one. The person stays signed in **(my call; Campsites signs them out and asks them to sign in again)**. `RequireAuth` then applies the usual setup and paused rules.
- **Refused** (for example, the same password as before): Supabase's message, and the form stays.
- Someone already signed in who opens the page directly gets the form. Campsites does the same **(my call)**.

**Sign-up wording (fault 2).** The "check your email" message becomes: "If this email is new to Forge Outdoors, we've sent a link to confirm it. If you already have an account, from Campsites for example, no email will come: sign in with that password." Under it, "Sign in" and "Forgot your password?", both carrying the invite. The text is the same for everyone. The page doesn't look at whether Supabase returned a stand-in user.

## 5. Account deletion

### Approaches

| | How | Trade-off |
|---|---|---|
| **A. One shared function cleans up (chosen)** | Gear calls the existing `delete-account` Edge Function. That function, and `admin-delete-account`, remove the photo files before deleting the user. | Fixes all three ways to delete. Touches both repos and needs a deploy in order. |
| B. Gear's browser removes the files first | As Start over does, then calls the function unchanged. | Gear only, but deleting from Campsites still leaves photos behind. |
| C. A nightly sweep | Deletes files with no row. | Photos stay for up to a day after "deleted". Useful later as a safety net (D106), not as the main path. |

### Database (GearForge repo, one migration)

`gear.account_photo_files(p_profile_id uuid) returns setof text`, `security invoker`, empty `search_path`, execute granted to `service_role` only (revoked from `public`, `anon` and `authenticated`).

*Changed 2026-12-27, with plan v1.15 (D192): this said `security definer`. `service_role` can read both tables itself, so the function needs no rights of its owner's.*

It returns up to 1,000 names of `item-photos` files under `<household_id>/`, in name order, for each household where this person is the **only** member. It returns files with no `item_photo` row too. It never returns a file from a household with another member. Someone never set up in Gear gets none.

### Edge Functions (Campsites repo)

`delete-account` and `admin-delete-account` share one helper, which runs after the existing caller checks and before `deleteUser`:

1. Ask `gear.account_photo_files` for the person's files.
2. None: go on to `deleteUser`.
3. Otherwise remove them through the Storage API in batches of 100, then ask again from step 1.
4. If asking or removing fails, or a round leaves the same files in place, stop. Return 500 and **don't delete the account**.

The caller checks don't change: a person can delete only themselves, and `admin-delete-account` still requires a Campsites admin.

If it stops half way, some photos are gone and the account is still there. Running it again finishes the job. A photo uploaded from another tab between the last check and the delete could be left behind; that's accepted, and the D106 sweep would catch it.

### Screen (Gear)

A "Delete account" card at the bottom of Profile, built like the Start over card:

> **Delete account**
> This deletes your Forge Outdoors account, for Gear, Campsites and every other Forge Outdoors app. Your gear, kits, trips, locations, history, care tasks and photos are deleted, and so is everything you saved in Campsites. There is no undo.
>
> Type DELETE to confirm

- The button works only once DELETE is typed, and is off while the request runs.
- **Done:** forget kit drafts and any remembered invite, sign out on this device only (`scope: 'local'`, since the user no longer exists on the server), and go to the home page, which says "Your account has been deleted."
- **Failed:** "Your account wasn't deleted. Some photos may already be gone. Try again to finish." The person stays signed in.
- **Not shown to app admins (my call).** the owner's is the one admin account, and it's easy to be in the wrong account while testing. This is a guard against accidents in the page, not a rule on the server.
- No password is asked for again **(my call)**. Campsites doesn't ask either.

What the database already does: the user row cascades to `public.profile`, memberships and Gear's settings. A household with no members left is deleted with everything in it. A used invite stays used, so a deleted tester needs a new invite to come back.

## 6. Email

The Auth email settings are shared by both apps. Custom SMTP is on through Resend, and `https://gear.forgeoutdoors.app/**` is on the redirect list (the owner's screenshots, 2026-12-25).

**The owner checks in the Supabase dashboard (about 10 minutes, before testers):**
1. Sender name is "Forge Outdoors".
2. The "Confirm signup" and "Reset password" templates don't name Campsites alone, and their links use `{{ .ConfirmationURL }}`. A template built on `{{ .SiteURL }}` would send Gear's users to Campsites. Suggested texts:
   - Confirm: subject "Confirm your Forge Outdoors account"; body "Confirm this email address to finish creating your Forge Outdoors account. It works for both Campsites and Gear."
   - Reset: subject "Set a new Forge Outdoors password"; body "Use this link to set a new password. It changes your password for both Campsites and Gear. If you didn't ask for this, ignore this email."
3. The hourly email limit under Auth rate limits suits the number of testers invited on one day.

The sender's domain is `mail.farmer-forge.com`, which testers won't recognise next to "Forge Outdoors". The invite message should mention it. Moving to a `forgeoutdoors.app` sender is out of scope.

## 7. Order of work

Each step works with only the ones before it live.

1. **Password reset and the sign-up wording** (Gear). No dependencies, so it can ship first.
2. **The migration** (Gear), then live through `outdoor-db`.
3. **The two Edge Functions** (Campsites), deployed only after step 2 is live. Before that, the missing database function would make every deletion fail.
4. **The Delete account card** (Gear), merged only after step 3 is live. Before that, it would leave photos behind.

Steps 1 and 4 go live on merge, because GearForge's `main` deploys to production. Steps 2 and 3 are hosted changes. All four need the owner's go. Step 3 belongs to the Campsite loop's session and is handed over in Tongs.

## 8. Testing

On a throwaway stack with email confirmation **on** and its local mail catcher, because the normal local config has confirmation off and hides fault 2.

- **pgTAP for `account_photo_files`:** files of a sole member, including one with no row; nothing from a household with a second member; nothing for someone never set up; the 1,000 limit; `anon` and `authenticated` refused.
- **Edge Functions:** no files; more than 1,000 files; a Storage failure leaves the account in place; a second run finishes; no token gets 401; a non-admin gets 403 from the admin function; another person's files are untouched.
- **Browser, 1440 and 390 px:** the whole reset from the emailed link, then sign-in with the new password works and with the old one fails; a link used twice; an expired-link address while signed in as someone else; an unknown email shows the same message as a known one; the invite survives a reset; an existing confirmed user signs up and sees the new wording, and the mail catcher shows no mail was sent.
- **Browser, deletion:** the button stays off until DELETE is typed; afterwards the user, household and files are gone, and signing in fails; a failed call keeps the person signed in; an app admin doesn't see the card.
- **Live, by the owner with a plus address:** sign up in Campsites, open a Gear invite and sign in with the same password, add a photo, reset the password from Gear, sign in to both sites with the new one, then delete from Gear and check that Campsites refuses the sign-in.

## 9. Done means

- [ ] A tester can get back in after forgetting their password, without the owner's help.
- [ ] Deleting from Gear, from Campsites, or by a Campsites admin leaves no user, no solo household and no photo files.
- [ ] A Campsites user who tries to sign up in Gear is told to sign in.
- [ ] The email checks in section 6 are done, and the owner's live run in section 8 passes.
