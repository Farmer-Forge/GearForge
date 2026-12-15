// CONSOLE CHECK — crawls the app's production build in headless Chromium and
// fails on any console error, uncaught page error or failed request to the
// app's own files. Part of the loop's gate (app-check.sh), and runnable by
// hand in the worker image:
//
//   CONSOLE_CHECK_USERS=pat@gearforge.test node ralphloop/console-check.mjs dist
//
// It needs no list of pages: from "/" it follows every same-site link
// (<a href>) breadth first, up to MAX_PAGES per visitor, so pages the app gains
// task by task are checked as soon as something links to them. It crawls once
// signed out, then once as each dev-seed user named in CONSOLE_CHECK_USERS
// (comma-separated; app-check.sh lists the ones that exist). Links that look
// like signing out are not followed. Signed in, a page that lands on the
// sign-in page counts as a problem (the session didn't take).
//
// Contract with the app (spec section 8): the sign-in page is /sign-in, and
// supabase-js keeps its session in localStorage under its default key.
//
// Needs the worker image: Playwright is installed globally there and found
// through NODE_PATH.
import { createRequire } from 'node:module';
import { serveSpa } from './serve-spa.mjs';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');

const BUILD_DIR = process.argv[2];
const SUPABASE_URL = process.env.SUPABASE_URL;
const ANON_KEY = process.env.SUPABASE_ANON_KEY;
if (!BUILD_DIR || !SUPABASE_URL || !ANON_KEY) {
  console.error('usage: SUPABASE_URL=… SUPABASE_ANON_KEY=… [CONSOLE_CHECK_USERS=a@x,b@y] node console-check.mjs <build dir>');
  process.exit(2);
}

// The dev seed's accounts and their dev-only passwords (supabase/seed.sql).
const PASSWORDS = {
  'admin@gearforge.test': 'gearforge-admin',
  'pat@gearforge.test': 'gearforge-pat',
  'robin@gearforge.test': 'gearforge-robin',
  'sam@gearforge.test': 'gearforge-sam',
};
const USERS = (process.env.CONSOLE_CHECK_USERS || '').split(',').map((s) => s.trim()).filter(Boolean);

const MAX_PAGES = 25;
const SETTLE_MS = 800;
const SIGN_IN_PATH = /^\/sign-in\/?$/;
const SIGN_OUT_LINK = /sign[\s_-]?out|log[\s_-]?out/i;

const problems = [];
let pagesChecked = 0;

// supabase-js's default storage key: sb-<first label of the API host>-auth-token.
const STORAGE_KEY = `sb-${new URL(SUPABASE_URL).hostname.split('.')[0]}-auth-token`;

async function signIn(email) {
  const password = PASSWORDS[email];
  if (!password) throw new Error(`no dev password known for ${email}`);
  const res = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: 'POST',
    headers: { apikey: ANON_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password }),
  });
  if (!res.ok) throw new Error(`sign-in as ${email} failed: HTTP ${res.status} ${await res.text()}`);
  const session = await res.json();
  if (!session.expires_at) session.expires_at = Math.floor(Date.now() / 1000) + session.expires_in;
  return session;
}

async function newContext(browser, session) {
  const context = await browser.newContext();
  if (session) {
    await context.addInitScript(
      ([key, value]) => {
        if (!window.localStorage.getItem(key)) window.localStorage.setItem(key, value);
      },
      [STORAGE_KEY, JSON.stringify(session)],
    );
  }
  return context;
}

// Same-site paths a page links to, without hashes, files or sign-out links.
async function linksOn(page, base) {
  const found = await page.$$eval('a[href]', (as) => as.map((a) => ({ href: a.href, text: a.textContent || '' })));
  const out = [];
  for (const { href, text } of found) {
    let u;
    try { u = new URL(href); } catch { continue; }
    if (u.origin !== new URL(base).origin) continue;
    if (/\.[a-z0-9]+$/i.test(u.pathname)) continue;
    if (SIGN_OUT_LINK.test(u.pathname) || SIGN_OUT_LINK.test(text)) continue;
    out.push(u.pathname + u.search);
  }
  return out;
}

async function visit(context, base, path, who, signedIn) {
  const page = await context.newPage();
  const where = `[${who}] ${path}`;
  page.on('console', (msg) => {
    if (msg.type() === 'error') problems.push(`${where}: console error: ${msg.text()}`);
  });
  page.on('pageerror', (err) => problems.push(`${where}: uncaught error: ${err.stack || err.message}`));
  page.on('requestfailed', (req) => {
    if (req.url().startsWith(base)) problems.push(`${where}: request failed: ${req.url()} (${req.failure()?.errorText})`);
  });
  let links = [];
  try {
    await page.goto(base + path, { waitUntil: 'load', timeout: 30000 });
    await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
    await page.waitForTimeout(SETTLE_MS);
    const landed = new URL(page.url()).pathname;
    if (signedIn && SIGN_IN_PATH.test(landed) && !SIGN_IN_PATH.test(path)) {
      problems.push(`${where}: ended on ${landed} while signed in (the session didn't take?)`);
    }
    links = await linksOn(page, base);
  } catch (err) {
    problems.push(`${where}: didn't load: ${err.message}`);
  }
  pagesChecked += 1;
  await page.close();
  return links;
}

async function crawl(browser, base, who, session) {
  const context = await newContext(browser, session);
  const seen = new Set(['/']);
  const queue = ['/'];
  let visited = 0;
  while (queue.length && visited < MAX_PAGES) {
    const path = queue.shift();
    const links = await visit(context, base, path, who, Boolean(session));
    visited += 1;
    for (const l of links) {
      if (!seen.has(l)) { seen.add(l); queue.push(l); }
    }
  }
  await context.close();
  console.log(`  ${who}: ${visited} page(s): ${[...seen].slice(0, visited).join(' ')}`);
}

const { server, url: base } = await serveSpa(BUILD_DIR);
const browser = await chromium.launch();
try {
  await crawl(browser, base, 'signed out', null);
  for (const email of USERS) {
    await crawl(browser, base, email, await signIn(email));
  }
} catch (err) {
  problems.push(`console check failed to run: ${err.stack || err.message}`);
} finally {
  await browser.close();
  server.close();
}

if (problems.length) {
  console.log(`CONSOLE CHECK FAILED: ${problems.length} problem(s) on ${pagesChecked} page load(s):`);
  for (const p of problems) console.log(`  - ${p}`);
  process.exit(1);
}
console.log(`CONSOLE CHECK PASSED: ${pagesChecked} page loads, no console errors.`);
