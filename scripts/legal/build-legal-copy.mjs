#!/usr/bin/env node
// Builds every published artifact of one legal-copy revision from legal-copy/<revision>/.
//
//   node scripts/legal/build-legal-copy.mjs                      # newest revision: write migration, seed and JSON
//   node scripts/legal/build-legal-copy.mjs --check              # fail if any artifact is out of date
//   node scripts/legal/build-legal-copy.mjs --revision <name>    # pick a revision folder explicitly
//
// Outputs (all generated, do not edit by hand):
//   - src/main/resources/db/migration/<manifest.migration>
//   - scripts/sql/seed-legal-documents.sql (only the statements of the listed slugs)
//   - legal-copy/published-legal-copy.json (read by the frontend sync and the demo launcher)
//
// A migration is frozen by Flyway's checksum once it has run anywhere, so this script refuses to
// change an existing migration file. Fix copy in a NEW revision folder with a NEW migration;
// pass --rewrite-migration only while the migration has never been applied to any database.

import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const COPY_ROOT = join(ROOT, 'legal-copy');
const REVISION_PATTERN = /^legal-\d{4}-\d{2}-\d{2}-r\d+$/;

const args = process.argv.slice(2);
const checkOnly = args.includes('--check');
const rewriteMigration = args.includes('--rewrite-migration');
const revisionArg = args.includes('--revision') ? args[args.indexOf('--revision') + 1] : null;
const VERSION = revisionArg ?? readdirSync(COPY_ROOT).filter((name) => REVISION_PATTERN.test(name)).sort().at(-1);
if (!VERSION || !REVISION_PATTERN.test(VERSION)) throw new Error(`No legal-copy revision found (got ${VERSION})`);

const COPY_DIR = join(COPY_ROOT, VERSION);
const manifest = JSON.parse(readFileSync(join(COPY_DIR, 'manifest.json'), 'utf8'));
if (manifest.version !== VERSION) throw new Error(`manifest.version ${manifest.version} != ${VERSION}`);
if (!/^V\d+__[a-z0-9_]+\.sql$/.test(manifest.migration ?? '')) throw new Error('manifest.migration must name a Flyway file');
if (!manifest.baselineLabel) throw new Error('manifest.baselineLabel is required');

const LABEL = manifest.migration.split('__')[0];
const TMP = `chargeops_legal_${LABEL.toLowerCase()}`;
const MIGRATION = join(ROOT, 'src', 'main', 'resources', 'db', 'migration', manifest.migration);
const SEED = join(ROOT, 'scripts', 'sql', 'seed-legal-documents.sql');
const PUBLISHED = join(COPY_ROOT, 'published-legal-copy.json');
const SEED_MARKER = `-- ${VERSION}: listed slugs are generated from legal-copy/${VERSION}/ by scripts/legal/build-legal-copy.mjs.`;
const SEED_MARKER_PATTERN = /^-- legal-\S+: listed slugs are generated from .*build-legal-copy\.mjs\.\n/m;
const retire = manifest.retire ?? [];
const retiredSlugs = [...new Set([...(manifest.previouslyRetired ?? []), ...retire.map((r) => r.slug)])];

const md5 = (text) => createHash('md5').update(text, 'utf8').digest('hex');
const sqlText = (value) => (value === null || value === undefined ? 'NULL' : `'${String(value).replace(/'/g, "''")}'`);
const comment = (lines) => lines.map((line) => `-- ${line}`.trimEnd()).join('\n');

function readContent(file) {
  const text = readFileSync(join(COPY_DIR, file), 'utf8').replace(/\r\n/g, '\n').replace(/^﻿/, '').trimEnd();
  if (!text.startsWith('# ')) throw new Error(`${file} must start with a level-1 heading`);
  return text;
}

function dollar(tag, content) {
  const quote = `$${tag}$`;
  if (content.includes(quote)) throw new Error(`content contains its own dollar quote ${quote}`);
  return `${quote}${content}${quote}`;
}

const documents = manifest.documents.map((doc) => {
  const content = readContent(doc.file);
  const { desired } = doc;
  if (!desired.summary) throw new Error(`${doc.slug}: summary required`);
  if (desired.eyebrow && desired.eyebrow.length > 100) throw new Error(`${doc.slug}: eyebrow > 100 chars`);
  if (desired.title.length > 255) throw new Error(`${doc.slug}: title > 255 chars`);
  if (!['ALL', 'DRIVER', 'OWNER'].includes(desired.targetAudience)) throw new Error(`${doc.slug}: bad audience`);
  if (/\b(CR|BP|CI|SF|RL|FG)-0\d\b|ChargeOps Vault|Căn cứ nghiệp vụ|Business references/.test(content)) {
    throw new Error(`${doc.slug}: internal reference codes must not appear in reader copy`);
  }
  return { ...doc, content, contentMd5: md5(content), tag: `legal_${doc.slug.replace(/-/g, '_')}` };
});

// ---------------------------------------------------------------- migration
const EXPECTED_COLUMNS = `    slug text PRIMARY KEY,
    expected_doc_type text NOT NULL,
    expected_target_audience text NOT NULL,
    expected_title text NOT NULL,
    expected_eyebrow text,
    expected_summary text,
    expected_version text NOT NULL,
    expected_locale text NOT NULL,
    expected_content_md5 text NOT NULL`;

const expectedValues = (slug, b) => [
  sqlText(slug), sqlText(b.docType), sqlText(b.targetAudience), sqlText(b.title), sqlText(b.eyebrow),
  sqlText(b.summary), sqlText(b.version), sqlText(b.locale), sqlText(b.contentMd5),
];

const baselineMatch = (alias) => `md5(d.content) = ${alias}.expected_content_md5
       AND ROW(d.doc_type::text, d.target_audience::text, d.title::text, d.eyebrow::text, d.summary::text, d.version::text, d.locale::text)
           IS NOT DISTINCT FROM ROW(${alias}.expected_doc_type, ${alias}.expected_target_audience, ${alias}.expected_title, ${alias}.expected_eyebrow, ${alias}.expected_summary, ${alias}.expected_version, ${alias}.expected_locale)`;

function buildMigration() {
  const copyRows = documents.map((d) => `    (${[
    ...expectedValues(d.slug, d.baseline),
    sqlText(d.desired.targetAudience), sqlText(d.desired.title), sqlText(d.desired.eyebrow), sqlText(d.desired.summary),
    dollar(d.tag, d.content), sqlText(VERSION),
  ].join(', ')})`);
  const retireRows = retire.map((r) => `    (${expectedValues(r.slug, r.baseline).join(', ')})`);

  const retireTable = retire.length === 0 ? '' : `
CREATE TEMP TABLE ${TMP}_retire (
${EXPECTED_COLUMNS}
) ON COMMIT DROP;

INSERT INTO ${TMP}_retire VALUES
${retireRows.join(',\n')};
`;

  const retireBlock = retire.length === 0 ? '' : `
    SELECT string_agg(r.slug, ', ' ORDER BY r.slug)
      INTO skipped_retire
      FROM ${TMP}_retire r
      JOIN legal_documents d ON d.slug = r.slug
     WHERE d.deleted_at IS NULL
       AND d.is_active
       AND NOT (${baselineMatch('r')});

    UPDATE legal_documents d
       SET is_active = false,
           updated_at = transaction_timestamp(),
           updated_by = NULL
      FROM ${TMP}_retire r
     WHERE d.slug = r.slug
       AND d.deleted_at IS NULL
       AND d.is_active
       AND ${baselineMatch('r')};
    GET DIAGNOSTICS retired_count = ROW_COUNT;
`;

  return `-- ${LABEL}: Publish the plain-language legal copy ${VERSION}.
-- GENERATED by scripts/legal/build-legal-copy.mjs from legal-copy/${VERSION}/. Do not edit by hand.
--
${comment(manifest.notes ?? [])}
--
-- A row is rewritten only while every editorial field still matches ${manifest.baselineLabel}.
-- A row edited since then (for example by an Admin) is preserved and reported as a warning.
-- Rows that already carry ${VERSION} are left alone, so databases seeded from the regenerated
-- scripts/sql/seed-legal-documents.sql are not touched. Missing slugs are skipped: on a fresh
-- database the manual seed publishes the same copy. IDs, keywords, effective dates and creation
-- metadata are preserved; updated_by is cleared because the migration, not an Admin, made the edit.

SET LOCAL lock_timeout = '10s';
SET LOCAL statement_timeout = '30s';

DO $preflight$
BEGIN
    IF to_regclass('legal_documents') IS NULL THEN
        RAISE EXCEPTION 'Missing legal_documents; V25 must be applied before ${LABEL}.';
    END IF;
END
$preflight$;

LOCK TABLE legal_documents IN SHARE ROW EXCLUSIVE MODE;

CREATE TEMP TABLE ${TMP}_copy (
${EXPECTED_COLUMNS},
    desired_target_audience text NOT NULL,
    desired_title text NOT NULL,
    desired_eyebrow text,
    desired_summary text NOT NULL,
    desired_content text NOT NULL,
    desired_version text NOT NULL
) ON COMMIT DROP;

INSERT INTO ${TMP}_copy VALUES
${copyRows.join(',\n')};
${retireTable}
DO $publish$
DECLARE
    skipped_copy text;
    skipped_retire text;
    updated_count integer := 0;
    retired_count integer := 0;
BEGIN
    SELECT string_agg(u.slug, ', ' ORDER BY u.slug)
      INTO skipped_copy
      FROM ${TMP}_copy u
      JOIN legal_documents d ON d.slug = u.slug
     WHERE d.version IS DISTINCT FROM u.desired_version
       AND (d.deleted_at IS NOT NULL OR NOT (${baselineMatch('u')}));

    UPDATE legal_documents d
       SET target_audience = u.desired_target_audience,
           title = u.desired_title,
           eyebrow = u.desired_eyebrow,
           summary = u.desired_summary,
           content = u.desired_content,
           version = u.desired_version,
           updated_at = transaction_timestamp(),
           updated_by = NULL
      FROM ${TMP}_copy u
     WHERE d.slug = u.slug
       AND d.deleted_at IS NULL
       AND ${baselineMatch('u')};
    GET DIAGNOSTICS updated_count = ROW_COUNT;
${retireBlock}
    IF skipped_copy IS NOT NULL THEN
        RAISE WARNING '${LABEL} preserved legal rows that no longer match ${manifest.baselineLabel}: %', skipped_copy;
    END IF;
    IF skipped_retire IS NOT NULL THEN
        RAISE WARNING '${LABEL} did not deactivate edited legal rows: %', skipped_retire;
    END IF;
    RAISE NOTICE '${LABEL} legal publication completed: % rows rewritten, % duplicate rows deactivated.', updated_count, retired_count;
END
$publish$;
`;
}

// ---------------------------------------------------------------- seed
function findSeedStatement(seed, slug) {
  const head = `INSERT INTO chargeops_legal_seed VALUES (\n'${slug}',`;
  const start = seed.indexOf(head);
  if (start < 0) return null;
  if (seed.indexOf(head, start + 1) >= 0) throw new Error(`seed has two statements for ${slug}`);
  const open = seed.indexOf('$document$', start);
  const close = seed.indexOf('$document$', open + '$document$'.length);
  const end = seed.indexOf(');', close);
  if (open < 0 || close < 0 || end < 0) throw new Error(`cannot parse seed statement for ${slug}`);
  return { start, end: end + 2 };
}

function buildSeed() {
  let seed = readFileSync(SEED, 'utf8').replace(/\r\n/g, '\n');
  for (const d of documents) {
    const found = findSeedStatement(seed, d.slug);
    if (!found) continue; // English additions published by V71 are not part of the manual seed.
    if (d.content.includes('$document$')) throw new Error(`${d.slug} content contains $document$`);
    const statement = [
      'INSERT INTO chargeops_legal_seed VALUES (',
      `${sqlText(d.slug)},`,
      `${sqlText(d.baseline.docType)},`,
      `${sqlText(d.desired.targetAudience)},`,
      `${sqlText(d.desired.title)},`,
      `${sqlText(d.desired.eyebrow)},`,
      `${sqlText(d.desired.summary)},`,
      `$document$${d.content}$document$,`,
      `${sqlText(VERSION)},${sqlText(d.baseline.locale)});`,
    ].join('\n');
    seed = seed.slice(0, found.start) + statement + seed.slice(found.end);
  }
  for (const r of retire) {
    const found = findSeedStatement(seed, r.slug);
    if (!found) continue;
    const note = `-- Retired in ${VERSION}: ${r.slug}. ${r.reason ?? ''}\n-- Flyway ${LABEL} deactivates it on existing databases; fresh databases never create it.`;
    seed = seed.slice(0, found.start) + note + seed.slice(found.end);
  }
  seed = SEED_MARKER_PATTERN.test(seed)
    ? seed.replace(SEED_MARKER_PATTERN, `${SEED_MARKER}\n`)
    : seed.replace('\n', `\n${SEED_MARKER}\n`);
  return seed;
}

// ---------------------------------------------------------------- published JSON
function buildPublished() {
  return JSON.stringify({
    version: VERSION,
    generatedFrom: `legal-copy/${VERSION}/manifest.json`,
    documents: documents.map((d) => ({
      slug: d.slug,
      docType: d.baseline.docType,
      targetAudience: d.desired.targetAudience,
      locale: d.baseline.locale,
      title: d.desired.title,
      eyebrow: d.desired.eyebrow,
      summary: d.desired.summary,
      version: VERSION,
      contentMd5: d.contentMd5,
      content: d.content,
    })),
    retired: retiredSlugs,
  }, null, 2) + '\n';
}

const outputs = [
  [MIGRATION, buildMigration(), 'migration'],
  [SEED, buildSeed(), 'seed'],
  [PUBLISHED, buildPublished(), 'json'],
];

let stale = 0;
for (const [file, text, kind] of outputs) {
  const current = existsSync(file) ? readFileSync(file, 'utf8').replace(/\r\n/g, '\n') : null;
  const relative = file.slice(ROOT.length + 1);
  if (current === text) {
    console.log(`up to date  ${relative}`);
    continue;
  }
  if (checkOnly) {
    console.log(`OUT OF DATE ${relative}`);
    stale++;
    continue;
  }
  if (kind === 'migration' && current !== null && !rewriteMigration) {
    throw new Error(`${relative} already exists and differs. Applied migrations are frozen: create a new revision, `
      + 'or pass --rewrite-migration only if it has never run on any database.');
  }
  writeFileSync(file, text, 'utf8');
  console.log(`wrote       ${relative}`);
}
console.log(`${documents.length} documents, ${retire.length} retired now (${retiredSlugs.length} total), version ${VERSION}`);
if (stale) process.exit(1);
