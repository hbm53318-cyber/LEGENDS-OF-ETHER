const { chromium } = require("playwright");

(async () => {
  const errors = [];
  const browser = await chromium.launch({
    headless: true,
    args: [
      "--no-sandbox",
      "--enable-webgl",
      "--use-gl=angle",
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader"
    ]
  });
  try {
    const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 });
    page.on("pageerror", error => errors.push(error.message));
    await page.goto("http://127.0.0.1:4173/", { waitUntil: "domcontentloaded", timeout: 60000 });
    await page.waitForFunction(
      () => window.__ETHER_HERO_LOADED === true && window.__ETHER_WORLD_LOADED === true,
      null,
      { timeout: 90000 }
    );

    await page.locator('[data-path="حارس النور"]').click();
    await page.waitForFunction(() => document.querySelector("#startLayer").style.display === "none");
    await page.locator("#spell").click();
    const energy = await page.locator("#energyText").innerText();
    if (!energy.includes("85")) throw new Error("Ether spell did not spend 15 energy: " + energy);

    await page.locator("#ride").click();
    if (!(await page.locator("#ride").innerText()).includes("ترجّل")) throw new Error("Rune carriage did not mount");
    await page.locator("#ride").click();

    const before = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    await page.keyboard.down("ArrowUp");
    await page.waitForTimeout(500);
    await page.keyboard.up("ArrowUp");
    const after = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    if (after <= before + 1) throw new Error("Movement input did not move the hero");

    await page.locator("#mapButton").click();
    if (await page.locator("#mapLayer").evaluate(el => getComputedStyle(el).display) === "none") {
      throw new Error("World map did not open");
    }
    await page.locator("#closeMap").click();

    if (errors.length) throw new Error("Browser runtime errors: " + errors.join(" | "));
    console.log("Mobile browser smoke test passed: hero GLB, seven-realm world GLB, path choice, spell, carriage, movement and map.");
    await page.screenshot({ path: "/tmp/ether-mobile-smoke.png", fullPage: true });
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
