#!/usr/bin/env node
/** Capture deterministic game-UI states with Playwright. */

import fs from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { pathToFileURL } from "node:url";

function usage() {
  console.log(`Usage: node capture_ui_states.mjs --config ui-capture.config.json

The target project must provide deterministic URLs or selectors for each state.
Supported actions: click, hover, focus, press, tap, fill, wait, waitFor,
setAttribute, and dispatch.

The script dynamically imports 'playwright'. Install it in the target project
before running actual captures.`);
}

function parseArgs(argv) {
  let config = null;
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === "-h" || arg === "--help") return { help: true };
    if (arg === "--config") {
      config = argv[++i];
      continue;
    }
    throw new Error(`Unknown option: ${arg}`);
  }
  if (!config) throw new Error("--config is required");
  return { help: false, config };
}

function sanitize(value) {
  return String(value).replace(/[^a-zA-Z0-9._-]+/g, "-").replace(/^-+|-+$/g, "") || "capture";
}

async function performAction(page, action) {
  const type = action?.type;
  const selector = action?.selector;
  const locator = selector ? page.locator(selector).first() : null;

  switch (type) {
    case "click":
      if (!locator) throw new Error("click requires selector");
      await locator.click(action.options || {});
      break;
    case "hover":
      if (!locator) throw new Error("hover requires selector");
      await locator.hover(action.options || {});
      break;
    case "focus":
      if (!locator) throw new Error("focus requires selector");
      await locator.focus();
      break;
    case "press":
      if (!action.key) throw new Error("press requires key");
      if (locator) await locator.press(action.key, action.options || {});
      else await page.keyboard.press(action.key, action.options || {});
      break;
    case "tap":
      if (!locator) throw new Error("tap requires selector");
      await locator.tap(action.options || {});
      break;
    case "fill":
      if (!locator) throw new Error("fill requires selector");
      await locator.fill(String(action.value ?? ""));
      break;
    case "wait":
      await page.waitForTimeout(Number(action.ms ?? 100));
      break;
    case "waitFor":
      if (!locator) throw new Error("waitFor requires selector");
      await locator.waitFor({ state: action.state || "visible", timeout: action.timeoutMs });
      break;
    case "setAttribute":
      if (!locator || !action.name) throw new Error("setAttribute requires selector and name");
      await locator.evaluate((element, data) => element.setAttribute(data.name, String(data.value)), {
        name: action.name,
        value: action.value ?? "",
      });
      break;
    case "dispatch":
      if (!locator || !action.event) throw new Error("dispatch requires selector and event");
      await locator.dispatchEvent(action.event, action.eventInit || {});
      break;
    default:
      throw new Error(`Unsupported action type: ${type}`);
  }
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

  const configPath = path.resolve(args.config);
  const config = JSON.parse(await fs.readFile(configPath, "utf8"));
  const baseUrl = config.baseUrl;
  if (!baseUrl) throw new Error("Config requires baseUrl");
  if (!Array.isArray(config.viewports) || config.viewports.length === 0) throw new Error("Config requires at least one viewport");
  if (!Array.isArray(config.states) || config.states.length === 0) throw new Error("Config requires at least one state");

  let playwright;
  try {
    playwright = await import("playwright");
  } catch (error) {
    throw new Error("Playwright is not installed in the target project. Install 'playwright' before running captures.");
  }

  const outputDir = path.resolve(path.dirname(configPath), config.outputDir || "artifacts/ui-captures");
  await fs.mkdir(outputDir, { recursive: true });
  const browser = await playwright.chromium.launch({ headless: config.headless !== false });
  const summary = {
    config: configPath,
    baseUrl,
    startedAt: new Date().toISOString(),
    captures: [],
    failures: [],
  };

  try {
    for (const viewport of config.viewports) {
      const viewportName = sanitize(viewport.name || `${viewport.width}x${viewport.height}`);
      const context = await browser.newContext({
        viewport: { width: viewport.width, height: viewport.height },
        deviceScaleFactor: viewport.deviceScaleFactor || config.deviceScaleFactor || 1,
        isMobile: Boolean(viewport.isMobile),
        hasTouch: Boolean(viewport.hasTouch),
        colorScheme: viewport.colorScheme || config.colorScheme || "dark",
        reducedMotion: viewport.reducedMotion || config.reducedMotion || "no-preference",
        locale: viewport.locale || config.locale,
      });
      const page = await context.newPage();
      page.setDefaultTimeout(config.timeoutMs || 15000);

      for (const state of config.states) {
        if (Array.isArray(state.viewports) && !state.viewports.includes(viewport.name)) continue;
        const stateName = sanitize(state.name);
        const filename = `${viewportName}__${stateName}.png`;
        const outputPath = path.join(outputDir, filename);
        const url = new URL(state.path || "/", baseUrl).toString();
        try {
          await page.goto(url, { waitUntil: state.waitUntil || config.waitUntil || "networkidle" });
          if (state.waitFor) {
            await page.locator(state.waitFor).first().waitFor({ state: "visible", timeout: state.timeoutMs || config.timeoutMs });
          }
          for (const action of state.actions || []) await performAction(page, action);
          if (state.captureDelayMs || config.captureDelayMs) {
            await page.waitForTimeout(state.captureDelayMs || config.captureDelayMs);
          }
          await page.screenshot({
            path: outputPath,
            fullPage: Boolean(state.fullPage ?? config.fullPage),
            animations: state.disableAnimations || config.disableAnimations ? "disabled" : "allow",
          });
          summary.captures.push({ viewport: viewport.name, state: state.name, url, file: outputPath });
          console.log(`Captured ${outputPath}`);
        } catch (error) {
          const failure = { viewport: viewport.name, state: state.name, url, error: error.message };
          summary.failures.push(failure);
          console.error(`Failed ${viewport.name}/${state.name}: ${error.message}`);
          try {
            await page.screenshot({ path: path.join(outputDir, `${viewportName}__${stateName}__FAILED.png`), fullPage: false });
          } catch {
            // Keep the original failure.
          }
        }
      }
      await context.close();
    }
  } finally {
    await browser.close();
  }

  summary.finishedAt = new Date().toISOString();
  await fs.writeFile(path.join(outputDir, "capture-summary.json"), `${JSON.stringify(summary, null, 2)}\n`, "utf8");
  return summary.failures.length ? 1 : 0;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().then((code) => process.exit(code)).catch((error) => {
    console.error(error.stack || error.message);
    process.exit(2);
  });
}
