#!/usr/bin/env node
// Bundle size budget check for Vite-style builds (dist/index.html + dist/assets).
//
// - "initial": the entry module script(s) of index.html plus every JS file it
//   modulepreloads. This is what the browser downloads before first render.
// - "lazy": every other JS chunk under the assets folder, checked one by one.
// Sizes are gzip-compressed (native zlib). Exits 1 when any budget is exceeded,
// 2 on usage or input errors.
//
// Usage: node scripts/check-bundle-size.mjs [--dist dist] [--initial-kib 150] [--lazy-kib 150]
// Rule: never raise a budget to make a build pass; make room instead
// (lazy-load, split, lighter alias) and measure real speed.
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { basename, join, relative, resolve } from "node:path";
import { parseArgs } from "node:util";
import { constants, gzipSync } from "node:zlib";

const DEFAULT_DIST_DIRECTORY = "dist";
const DEFAULT_INITIAL_BUDGET_KIB = 150;
const DEFAULT_LAZY_BUDGET_KIB = 150;
const ASSETS_DIRECTORY = "assets";
const ENTRY_HTML = "index.html";
const BYTES_PER_KIB = 1024;
const JAVASCRIPT_EXTENSION = /\.m?js$/;
const GZIP_LEVEL = constants.Z_DEFAULT_COMPRESSION;
const EXIT_OVER_BUDGET = 1;
const EXIT_USAGE_ERROR = 2;

// Attribute order inside the tags is not fixed, so each tag is matched first
// and its attributes are read afterwards.
const SCRIPT_TAG = /<script\b[^>]*>/gi;
const LINK_TAG = /<link\b[^>]*>/gi;
const readAttribute = (tag, name) =>
  new RegExp(`\\s${name}\\s*=\\s*["']?([^"'\\s>]+)`, "i").exec(tag)?.[1];

function fail(message) {
  console.error(`check-bundle-size: ${message}`);
  process.exit(EXIT_USAGE_ERROR);
}

function parseBudget(rawValue, optionName) {
  const value = Number(rawValue);
  if (!Number.isFinite(value) || value <= 0) fail(`--${optionName} must be a positive number`);
  return value * BYTES_PER_KIB;
}

function listJavaScriptFiles(directory) {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name);
    if (entry.isDirectory()) return listJavaScriptFiles(path);
    return JAVASCRIPT_EXTENSION.test(entry.name) ? [path] : [];
  });
}

// Maps a URL from index.html ("/base/assets/x.js?v=1") to a file in dist,
// whatever the configured `base` is. External URLs are ignored.
function resolveAssetUrl(url, distDirectory, filesByName) {
  if (/^(?:[a-z]+:)?\/\//i.test(url)) return undefined;
  const pathname = url.split(/[?#]/, 1)[0];
  const direct = join(distDirectory, pathname.replace(/^\.?\//, ""));
  if (existsSync(direct) && statSync(direct).isFile()) return direct;
  return filesByName.get(basename(pathname));
}

function collectInitialFiles(html, distDirectory, filesByName) {
  const urls = [];
  for (const tag of html.match(SCRIPT_TAG) ?? []) {
    const source = readAttribute(tag, "src");
    if (source && /\stype\s*=\s*["']?module/i.test(tag)) urls.push(source);
  }
  for (const tag of html.match(LINK_TAG) ?? []) {
    const href = readAttribute(tag, "href");
    if (href && /\srel\s*=\s*["']?modulepreload/i.test(tag)) urls.push(href);
  }
  const files = urls
    .map((url) => resolveAssetUrl(url, distDirectory, filesByName))
    .filter((file) => file !== undefined);
  return [...new Set(files)];
}

const gzipBytes = (file) => gzipSync(readFileSync(file), { level: GZIP_LEVEL }).byteLength;
const formatKib = (bytes) => `${(bytes / BYTES_PER_KIB).toFixed(1)} KiB`;

function main() {
  const { values } = parseArgs({
    options: {
      dist: { type: "string", default: DEFAULT_DIST_DIRECTORY },
      "initial-kib": { type: "string", default: String(DEFAULT_INITIAL_BUDGET_KIB) },
      "lazy-kib": { type: "string", default: String(DEFAULT_LAZY_BUDGET_KIB) },
    },
    strict: true,
  });
  const distDirectory = resolve(values.dist);
  const initialBudget = parseBudget(values["initial-kib"], "initial-kib");
  const lazyBudget = parseBudget(values["lazy-kib"], "lazy-kib");
  const htmlPath = join(distDirectory, ENTRY_HTML);
  const assetsDirectory = join(distDirectory, ASSETS_DIRECTORY);
  if (!existsSync(htmlPath)) fail(`${htmlPath} not found; run the build first`);
  if (!existsSync(assetsDirectory)) fail(`${assetsDirectory} not found`);

  const assetFiles = listJavaScriptFiles(assetsDirectory);
  const filesByName = new Map(assetFiles.map((file) => [basename(file), file]));
  const initialFiles = collectInitialFiles(readFileSync(htmlPath, "utf8"), distDirectory, filesByName);
  if (initialFiles.length === 0) fail(`no module script found in ${htmlPath}`);
  const initialSet = new Set(initialFiles);

  const rows = [];
  let initialTotal = 0;
  for (const file of initialFiles) {
    const size = gzipBytes(file);
    initialTotal += size;
    rows.push({ kind: "initial", file, size, budget: undefined });
  }
  rows.push({ kind: "initial", file: "TOTAL", size: initialTotal, budget: initialBudget });
  for (const file of assetFiles.filter((candidate) => !initialSet.has(candidate))) {
    rows.push({ kind: "lazy", file, size: gzipBytes(file), budget: lazyBudget });
  }

  const label = (row) => (row.file === "TOTAL" ? "TOTAL initial" : relative(distDirectory, row.file));
  const width = Math.max(...rows.map((row) => label(row).length), "File".length);
  console.log(`${"Kind".padEnd(8)} ${"File".padEnd(width)} ${"Gzip".padStart(11)} ${"Budget".padStart(11)}  Status`);
  let overBudget = 0;
  for (const row of rows) {
    const isOver = row.budget !== undefined && row.size > row.budget;
    if (isOver) overBudget += 1;
    const budget = row.budget === undefined ? "" : formatKib(row.budget);
    const status = row.budget === undefined ? "" : isOver ? "OVER" : "ok";
    console.log(
      `${row.kind.padEnd(8)} ${label(row).padEnd(width)} ${formatKib(row.size).padStart(11)} ${budget.padStart(11)}  ${status}`,
    );
  }
  if (overBudget > 0) {
    console.error(
      `\n${overBudget} budget(s) exceeded. Do not raise the budget: lazy-load, split or swap heavy dependencies, then measure.`,
    );
    process.exit(EXIT_OVER_BUDGET);
  }
  console.log("\nAll bundle budgets met.");
}

main();
