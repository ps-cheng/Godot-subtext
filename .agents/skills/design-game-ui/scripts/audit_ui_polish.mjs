#!/usr/bin/env node
/**
 * Static advisory audit for common game-UI polish defects.
 * It intentionally reports heuristics; screenshots and input tests remain mandatory.
 */

import fs from "node:fs/promises";
import path from "node:path";
import process from "node:process";

const SOURCE_EXTENSIONS = new Set([
  ".css", ".scss", ".sass", ".less",
  ".html", ".htm", ".jsx", ".tsx", ".vue", ".svelte",
]);
const SKIP_DIRS = new Set([".git", "node_modules", "dist", "build", "coverage", ".next", ".cache"]);
const SEVERITY_ORDER = { critical: 0, high: 1, medium: 2, low: 3 };

function usage() {
  console.log(`Usage: node audit_ui_polish.mjs [root] [--strict] [--json report.json]

Checks common issues such as:
  - hover without keyboard/gamepad focus
  - missing pressed or disabled states
  - clickable divs without keyboard semantics
  - outline removal without replacement
  - transition: all and layout-affecting transitions
  - animation without reduced-motion handling
  - hover-only CSS on touch-capable layouts
  - missing local assets referenced by CSS

--strict exits with status 1 when high or critical findings exist.`);
}

function parseArgs(argv) {
  let root = ".";
  let strict = false;
  let jsonOutput = null;
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === "-h" || arg === "--help") return { help: true };
    if (arg === "--strict") {
      strict = true;
      continue;
    }
    if (arg === "--json") {
      jsonOutput = argv[++i];
      if (!jsonOutput) throw new Error("--json requires a path");
      continue;
    }
    if (arg.startsWith("--")) throw new Error(`Unknown option: ${arg}`);
    root = arg;
  }
  return { help: false, root, strict, jsonOutput };
}

async function walk(directory) {
  const files = [];
  const entries = await fs.readdir(directory, { withFileTypes: true });
  for (const entry of entries) {
    if (entry.name.startsWith(".") && entry.name !== ".storybook") continue;
    const fullPath = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      if (!SKIP_DIRS.has(entry.name)) files.push(...await walk(fullPath));
    } else if (entry.isFile() && SOURCE_EXTENSIONS.has(path.extname(entry.name).toLowerCase())) {
      files.push(fullPath);
    }
  }
  return files;
}

function lineNumber(text, index) {
  return text.slice(0, Math.max(0, index)).split("\n").length;
}

function makeFinding(file, text, index, severity, rule, message) {
  return {
    severity,
    rule,
    file,
    line: lineNumber(text, index),
    message,
  };
}

function auditCss(file, text, projectRoot) {
  const findings = [];
  const lower = text.toLowerCase();
  const hasHover = /:hover\b/.test(text);
  const hasFocus = /:focus-visible\b|\[data-gamepad-focus(?:=|\])/.test(text);
  const hasButtonLanguage = /(?:^|[.\s#])(?:game-)?button\b|button\s*[:.{[]/im.test(text);

  if (hasHover && !hasFocus) {
    findings.push(makeFinding(file, text, text.search(/:hover\b/), "high", "state/hover-without-focus", "Hover styling exists without :focus-visible or an explicit gamepad-focus state."));
  }
  if (hasHover && !/@media\s*\([^)]*hover\s*:\s*hover/i.test(text)) {
    findings.push(makeFinding(file, text, text.search(/:hover\b/), "medium", "touch/unscoped-hover", "Hover styles are not guarded by a hover-capability media query; verify touch behavior."));
  }
  if (hasButtonLanguage && hasHover && !/:active\b|\[data-pressed(?:=|\])/i.test(text)) {
    findings.push(makeFinding(file, text, text.search(/:hover\b/), "medium", "state/missing-pressed", "Button-like styling has hover feedback but no pressed or active state."));
  }
  if (hasButtonLanguage && hasHover && !/:disabled\b|\[aria-disabled(?:=|\])/i.test(text)) {
    findings.push(makeFinding(file, text, text.search(/:hover\b/), "high", "state/missing-disabled", "Button-like styling has hover feedback but no disabled treatment."));
  }

  for (const match of text.matchAll(/outline\s*:\s*(?:none|0(?:\s+none)?)\s*;?/gi)) {
    const nearby = text.slice(Math.max(0, match.index - 500), Math.min(text.length, match.index + 1000));
    if (!/:focus-visible|data-gamepad-focus/i.test(nearby)) {
      findings.push(makeFinding(file, text, match.index, "high", "a11y/outline-removed", "Focus outline is removed without a nearby visible replacement."));
    }
  }

  for (const match of text.matchAll(/transition\s*:\s*all\b/gi)) {
    findings.push(makeFinding(file, text, match.index, "medium", "motion/transition-all", "Avoid transition: all; enumerate stable visual properties."));
  }

  for (const match of text.matchAll(/transition(?:-property)?\s*:[^;]*(?:\btop\b|\bleft\b|\bright\b|\bbottom\b|\bwidth\b|\bheight\b|\bmargin\b|\bpadding\b)[^;]*;/gi)) {
    findings.push(makeFinding(file, text, match.index, "medium", "motion/layout-transition", "Layout-affecting properties are transitioned; prefer transform or opacity to avoid UI shift."));
  }

  if ((/@keyframes\b/i.test(text) || /animation(?:-name)?\s*:/i.test(text)) && !/prefers-reduced-motion/i.test(text)) {
    findings.push(makeFinding(file, text, Math.max(0, text.search(/@keyframes\b|animation(?:-name)?\s*:/i)), "medium", "motion/no-reduced-motion", "Animation is present without a prefers-reduced-motion path."));
  }

  const colors = new Set(Array.from(text.matchAll(/#[0-9a-f]{3,8}\b|rgba?\([^)]*\)|hsla?\([^)]*\)/gi), (match) => match[0].toLowerCase()));
  if (colors.size > 12 && !/var\(--/i.test(text)) {
    findings.push(makeFinding(file, text, 0, "low", "theme/color-sprawl", `Found ${colors.size} hard-coded colors and no CSS custom-property use; verify token coherence.`));
  }

  for (const match of text.matchAll(/url\(\s*['"]?([^'"\)]+)['"]?\s*\)/gi)) {
    const raw = match[1].trim();
    if (!raw || /^(?:data:|https?:|#|var\()/i.test(raw)) continue;
    const withoutQuery = raw.split(/[?#]/, 1)[0];
    const resolved = path.resolve(path.dirname(file), withoutQuery);
    if (!resolved.startsWith(projectRoot)) continue;
    findings.push({
      ...makeFinding(file, text, match.index, "_asset_check", "asset/local-reference", raw),
      resolved,
    });
  }

  return findings;
}

function auditMarkup(file, text) {
  const findings = [];
  for (const match of text.matchAll(/<div\b[^>]*\bonClick\s*=\s*[^>]*>/gi)) {
    const tag = match[0];
    const hasRole = /\brole\s*=\s*["']button["']/i.test(tag);
    const hasTabIndex = /\btabIndex\s*=/i.test(tag);
    const hasKey = /\bonKey(?:Down|Up|Press)\s*=/i.test(tag);
    if (!(hasRole && hasTabIndex && hasKey)) {
      findings.push(makeFinding(file, text, match.index, "high", "input/clickable-div", "Clickable div lacks complete button semantics, focusability, or keyboard activation."));
    }
  }

  for (const match of text.matchAll(/<(?:span|div|button)\b[^>]*>[^<]*\p{Extended_Pictographic}[^<]*<\//gu)) {
    findings.push(makeFinding(file, text, match.index, "low", "placeholder/emoji-icon", "Emoji appears in production-facing markup; verify that platform-dependent emoji is intentional."));
  }

  for (const match of text.matchAll(/<select\b([^>]*)>/gi)) {
    if (!/\bclass(?:Name)?\s*=|\bdata-[\w-]+\s*=/i.test(match[1])) {
      findings.push(makeFinding(file, text, match.index, "low", "placeholder/unthemed-select", "Native select has no visible theme hook; verify it matches the game UI."));
    }
  }
  return findings;
}

async function resolveAssetFindings(findings) {
  const output = [];
  for (const finding of findings) {
    if (finding.severity !== "_asset_check") {
      output.push(finding);
      continue;
    }
    try {
      const stat = await fs.stat(finding.resolved);
      if (!stat.isFile()) throw new Error("not a file");
    } catch {
      output.push({
        severity: "medium",
        rule: finding.rule,
        file: finding.file,
        line: finding.line,
        message: `Referenced local asset does not exist: ${finding.message}`,
      });
    }
  }
  return output;
}

async function main() {
  let args;
  try {
    args = parseArgs(process.argv.slice(2));
  } catch (error) {
    console.error(error.message);
    usage();
    return 2;
  }
  if (args.help) {
    usage();
    return 0;
  }

  const root = path.resolve(args.root);
  const files = await walk(root);
  let findings = [];
  for (const file of files) {
    const text = await fs.readFile(file, "utf8");
    const extension = path.extname(file).toLowerCase();
    if ([".css", ".scss", ".sass", ".less", ".vue", ".svelte"].includes(extension)) {
      findings.push(...auditCss(file, text, root));
    }
    if ([".html", ".htm", ".jsx", ".tsx", ".vue", ".svelte"].includes(extension)) {
      findings.push(...auditMarkup(file, text));
    }
  }
  findings = await resolveAssetFindings(findings);
  findings.sort((a, b) => {
    const severity = SEVERITY_ORDER[a.severity] - SEVERITY_ORDER[b.severity];
    return severity || a.file.localeCompare(b.file) || a.line - b.line;
  });

  const relativeFindings = findings.map((finding) => ({
    ...finding,
    file: path.relative(root, finding.file) || path.basename(finding.file),
  }));
  const counts = relativeFindings.reduce((acc, finding) => {
    acc[finding.severity] = (acc[finding.severity] || 0) + 1;
    return acc;
  }, {});
  const report = { root, filesScanned: files.length, counts, findings: relativeFindings };

  for (const finding of relativeFindings) {
    console.log(`[${finding.severity.toUpperCase()}] ${finding.rule} ${finding.file}:${finding.line} — ${finding.message}`);
  }
  console.log(`Scanned ${files.length} files. Findings: ${relativeFindings.length}.`);

  if (args.jsonOutput) {
    const outputPath = path.resolve(args.jsonOutput);
    await fs.mkdir(path.dirname(outputPath), { recursive: true });
    await fs.writeFile(outputPath, `${JSON.stringify(report, null, 2)}\n`, "utf8");
  }

  const blocking = relativeFindings.some((finding) => finding.severity === "critical" || finding.severity === "high");
  return args.strict && blocking ? 1 : 0;
}

main().then((code) => process.exit(code)).catch((error) => {
  console.error(error.stack || error.message);
  process.exit(2);
});
