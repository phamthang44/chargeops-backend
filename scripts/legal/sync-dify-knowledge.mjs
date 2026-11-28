#!/usr/bin/env node
// Makes a Dify knowledge base hold exactly the current legal copy, so nobody has to hunt through
// the Dify UI by hand.
//
//   node scripts/legal/sync-dify-knowledge.mjs            # dry run: print the plan, change nothing
//   node scripts/legal/sync-dify-knowledge.mjs --apply    # carry the plan out
//   ... --keep "some-other-doc.md"                        # never disable this document (repeatable)
//   ... --force                                           # re-upload even unchanged documents
//
// Plan, per document in the knowledge base:
//   - name matches a current legal file  -> upload the new content (update-by-file) if it changed,
//                                           and enable it if it was disabled;
//   - duplicate of a name already kept   -> disable;
//   - any other enabled document         -> disable (old bkg067 sources, master handbook...).
//     Disabled documents stay in Dify and can be re-enabled; nothing is deleted.
//   - current legal file missing         -> create-by-file.
//
// Settings come from the environment or, if unset, from .env.demo / .env (values are never printed):
//   DIFY_DATASET_API_KEY  Knowledge API key (Dify > Knowledge > API, NOT the chat app key)
//   DIFY_DATASET_ID       the knowledge base ID (from its URL: /datasets/<id>/documents)
//   DIFY_BASE_URL         default https://api.dify.ai/v1
// The md5 of every uploaded file is remembered in legal-copy/.dify-sync-state.json (gitignored),
// so later runs skip unchanged documents and do not spend embedding tokens again.

import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const COPY_ROOT = join(ROOT, 'legal-copy');
const STATE_FILE = join(COPY_ROOT, '.dify-sync-state.json');

const args = process.argv.slice(2);
const apply = args.includes('--apply');
const force = args.includes('--force');
const keep = new Set(args.flatMap((arg, i) => (arg === '--keep' ? [args[i + 1]] : [])));

function setting(name, fallback) {
  if (process.env[name]) return process.env[name].trim();
  for (const file of ['.env.demo', '.env']) {
    const path = join(ROOT, file);
    if (!existsSync(path)) continue;
    const line = readFileSync(path, 'utf8').split(/\r?\n/).find((l) => new RegExp(`^\\s*${name}\\s*=`).test(l));
    if (line) return line.slice(line.indexOf('=') + 1).trim().replace(/^["']|["']$/g, '');
  }
  return fallback;
}

const apiKey = setting('DIFY_DATASET_API_KEY');
const datasetId = setting('DIFY_DATASET_ID');
const baseUrl = setting('DIFY_BASE_URL', 'https://api.dify.ai/v1').replace(/\/+$/, '');
if (!apiKey || !datasetId) {
  console.error('Set DIFY_DATASET_API_KEY and DIFY_DATASET_ID (environment, .env.demo or .env).');
  console.error('Dify > Knowledge > your knowledge base > API: create a Knowledge API key; the ID is in the URL.');
  process.exit(1);
}

// ---------------------------------------------------------------- desired files
const published = JSON.parse(readFileSync(join(COPY_ROOT, 'published-legal-copy.json'), 'utf8'));
const revisionDir = join(COPY_ROOT, published.version);
const desired = new Map();
for (const locale of ['vi', 'en']) {
  for (const file of readdirSync(join(revisionDir, locale)).filter((f) => f.endsWith('.md'))) {
    const content = readFileSync(join(revisionDir, locale, file), 'utf8').replace(/\r\n/g, '\n').trimEnd() + '\n';
    desired.set(file, { file, content, md5: createHash('md5').update(content, 'utf8').digest('hex') });
  }
}

// ---------------------------------------------------------------- Dify API
async function call(method, path, { json, form } = {}) {
  const response = await fetch(`${baseUrl}${path}`, {
    method,
    headers: { Authorization: `Bearer ${apiKey}`, ...(json ? { 'Content-Type': 'application/json' } : {}) },
    body: json ? JSON.stringify(json) : form,
  });
  const text = await response.text();
  if (!response.ok) throw new Error(`${method} ${path} -> HTTP ${response.status}: ${text.slice(0, 300)}`);
  return text ? JSON.parse(text) : {};
}

async function listDocuments() {
  const all = [];
  for (let page = 1; ; page++) {
    const result = await call('GET', `/datasets/${datasetId}/documents?page=${page}&limit=100`);
    all.push(...result.data);
    if (!result.has_more) return all;
  }
}

function fileForm(doc, includeTechnique) {
  const form = new FormData();
  const data = { process_rule: { mode: 'automatic' } };
  if (includeTechnique) data.indexing_technique = setting('DIFY_INDEXING_TECHNIQUE', 'high_quality');
  form.append('data', JSON.stringify(data));
  form.append('file', new Blob([doc.content], { type: 'text/markdown' }), doc.file);
  return form;
}

// ---------------------------------------------------------------- plan
const state = existsSync(STATE_FILE) ? JSON.parse(readFileSync(STATE_FILE, 'utf8')) : {};
const uploaded = state[datasetId] ?? {};
const existing = await listDocuments();
const kept = new Map();
const plan = [];

for (const doc of existing) {
  const target = desired.get(doc.name);
  if (target && !kept.has(doc.name)) {
    kept.set(doc.name, doc);
    if (force || uploaded[doc.id] !== target.md5) plan.push({ action: 'update', doc, target });
    if (!doc.enabled) plan.push({ action: 'enable', doc });
  } else if (keep.has(doc.name)) {
    plan.push({ action: 'keep', doc });
  } else if (doc.enabled) {
    plan.push({ action: 'disable', doc, why: target ? 'duplicate name' : 'not in current legal copy' });
  }
}
for (const target of desired.values()) {
  if (!kept.has(target.file)) plan.push({ action: 'create', target });
}

console.log(`Knowledge base: ${existing.length} documents (${existing.filter((d) => d.enabled).length} enabled). Legal copy ${published.version}: ${desired.size} files.`);
const count = (action) => plan.filter((p) => p.action === action).length;
for (const p of plan) {
  const name = p.doc?.name ?? p.target.file;
  console.log(`  ${p.action.padEnd(8)} ${name}${p.why ? `  (${p.why})` : ''}`);
}
const unchanged = [...kept.keys()].filter((name) => !plan.some((p) => p.action === 'update' && p.doc.name === name));
if (unchanged.length) console.log(`  ${'same'.padEnd(8)} ${unchanged.length} documents already current`);
console.log(`Plan: ${count('create')} create, ${count('update')} update, ${count('enable')} enable, ${count('disable')} disable.`);

if (!apply) {
  console.log('Dry run only. Rerun with --apply to carry it out.');
  process.exit(0);
}

// ---------------------------------------------------------------- apply
for (const p of plan.filter((x) => x.action === 'create')) {
  const result = await call('POST', `/datasets/${datasetId}/document/create-by-file`, { form: fileForm(p.target, existing.length === 0) });
  uploaded[result.document.id] = p.target.md5;
  console.log(`created  ${p.target.file}`);
}
for (const p of plan.filter((x) => x.action === 'update')) {
  const result = await call('POST', `/datasets/${datasetId}/documents/${p.doc.id}/update-by-file`, { form: fileForm(p.target, false) });
  uploaded[result.document?.id ?? p.doc.id] = p.target.md5;
  console.log(`updated  ${p.doc.name}`);
}
for (const action of ['enable', 'disable']) {
  const ids = plan.filter((p) => p.action === action).map((p) => p.doc.id);
  if (ids.length === 0) continue;
  await call('PATCH', `/datasets/${datasetId}/documents/status/${action}`, { json: { document_ids: ids } });
  console.log(`${action}d ${ids.length} documents`);
}
state[datasetId] = uploaded;
writeFileSync(STATE_FILE, JSON.stringify(state, null, 2) + '\n', 'utf8');
console.log(`Done. New uploads are indexed in the background; rerun without --apply to confirm the plan is empty (${basename(STATE_FILE)} updated).`);
