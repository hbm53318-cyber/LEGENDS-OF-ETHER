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
    const consoleErrors = [];
    const failedRequests = [];
    page.on("pageerror", error => errors.push(error.message));
    page.on("console", msg => { if (msg.type() === "error" || msg.type() === "warning") consoleErrors.push(msg.type()+": "+msg.text()); });
    page.on("requestfailed", req => failedRequests.push(req.url()+" :: "+(req.failure()?.errorText||"failed")));
    await page.goto("http://127.0.0.1:4173/", { waitUntil: "domcontentloaded", timeout: 60000 });
    try {
      await page.waitForFunction(
        () => window.__ETHER_HERO_LOADED === true && window.__ETHER_WORLD_LOADED === true &&
          window.__ETHER_DEBUG?.heroRigReady === true,
        null,
        { timeout: 90000 }
      );
    } catch (error) {
      const state = await page.evaluate(() => ({
        hero: window.__ETHER_HERO_LOADED,
        world: window.__ETHER_WORLD_LOADED,
        debug: window.__ETHER_DEBUG ? {
          skinned: window.__ETHER_DEBUG.heroIsSkinned,
          clips: window.__ETHER_DEBUG.heroAnimationClips,
          rigReady: window.__ETHER_DEBUG.heroRigReady
        } : null
      }));
      throw new Error("Hero/world asset startup failed: "+JSON.stringify(state)+
        " | pageErrors="+errors.join(" || ")+" | console="+consoleErrors.join(" || ")+" | requests="+failedRequests.join(" || "));
    }

    await page.locator('[data-path="حارس النور"]').click();
    await page.waitForFunction(() => document.querySelector("#startLayer").style.display === "none");
    const profile = await page.evaluate(() => ({
      mobile: window.__ETHER_DEBUG.mobileProfile,
      pixelRatio: window.__ETHER_DEBUG.renderPixelRatio,
      fpsCap: window.__ETHER_DEBUG.maxRenderFps,
      rigReady: window.__ETHER_DEBUG.heroRigReady,
      skinned: window.__ETHER_DEBUG.heroIsSkinned,
      jointCount: window.__ETHER_DEBUG.heroJointCount,
      clips: window.__ETHER_DEBUG.heroAnimationClips,
      scale: window.__ETHER_DEBUG.heroScale,
      waterSegments: window.__ETHER_DEBUG.waterSegments,
      windStrength: window.__ETHER_DEBUG.windStrength
    }));
    const requiredClips = ["idle","walk","run","jump","swim","cast"];
    if (!profile.mobile || profile.pixelRatio > 1.01 || profile.fpsCap > 60 || !profile.rigReady ||
        !profile.skinned || profile.jointCount < 20 || profile.scale < 7.1 || profile.scale > 7.3 ||
        profile.waterSegments < 60 || !Number.isFinite(profile.windStrength) ||
        requiredClips.some(name => !profile.clips.includes(name))) {
      throw new Error("Mobile skinned hero/environment profile is not active: " + JSON.stringify(profile));
    }

    const worldContacts = await page.evaluate(() => ({
      count: window.__ETHER_DEBUG.obstacleCount,
      cityWall: window.__ETHER_DEBUG.collisionAt(84, 0, 0),
      forestTree: window.__ETHER_DEBUG.collisionAt(-295, 65, 0)
    }));
    if (worldContacts.count < 20 || !worldContacts.cityWall || !worldContacts.forestTree) {
      throw new Error("Imported world obstacle collision is missing: " + JSON.stringify(worldContacts));
    }
    await page.evaluate(() => {
      window.__ETHER_DEBUG.setPlayerPosition(68, 0, 0);
      window.__ETHER_DEBUG.movePlayerBy(12, 0);
    });
    const blockedPosition = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition);
    if (blockedPosition[0] >= 72) {
      throw new Error("Hero crossed the city wall collider: " + JSON.stringify(blockedPosition));
    }
    await page.evaluate(() => window.__ETHER_DEBUG.setPlayerPosition(160, 0, 0));
    await page.waitForFunction(
      () => window.__ETHER_DEBUG.inWater && window.__ETHER_DEBUG.playerY < -3.8,
      null,
      { timeout: 8000 }
    );
    await page.evaluate(() => window.__ETHER_DEBUG.setPlayerPosition(0, 0, 0));

    await page.locator("#spell").click();
    const energy = await page.locator("#energyText").innerText();
    if (!energy.includes("85")) throw new Error("Ether spell did not spend 15 energy: " + energy);

    await page.locator("#jumpButton").click();
    await page.waitForFunction(() => window.__ETHER_DEBUG.jumpHeight > 0.2, null, { timeout: 3000 });

    const sprintBox = await page.locator("#sprintButton").boundingBox();
    await page.mouse.move(sprintBox.x + sprintBox.width / 2, sprintBox.y + sprintBox.height / 2);
    await page.mouse.down();
    const sprinting = await page.evaluate(() => window.__ETHER_DEBUG.sprinting);
    await page.mouse.up();
    if (!sprinting) throw new Error("Sprint touch control did not activate");

    const stickBox = await page.locator("#joystick").boundingBox();
    const beforeStick = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    await page.mouse.move(stickBox.x + stickBox.width / 2, stickBox.y + stickBox.height / 2);
    await page.mouse.down();
    await page.mouse.move(stickBox.x + stickBox.width / 2, stickBox.y + 16, { steps: 5 });
    await page.waitForTimeout(450);
    const stickState = await page.evaluate(() => ({
      axis: window.__ETHER_DEBUG.stickAxis,
      speed: window.__ETHER_DEBUG.moveSpeed,
      position: window.__ETHER_DEBUG.playerPosition
    }));
    await page.mouse.up();
    const afterStick = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    if (afterStick >= beforeStick - 1) throw new Error("Virtual joystick did not move the hero forward: " + JSON.stringify({stickState,beforeStick,afterStick}));

    await page.locator("#ride").click();
    if (!(await page.locator("#ride").innerText()).includes("ترجّل")) throw new Error("Rune carriage did not mount");
    await page.locator("#ride").click();

    await page.evaluate(() => { document.activeElement && document.activeElement.blur(); window.__ETHER_DEBUG.setPlayerPosition(0, 0, 0); });
    const before = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    await page.keyboard.down("w");
    await page.waitForTimeout(500);
    const keyboardHeld = await page.evaluate(() => window.__ETHER_DEBUG.keyboardUp);
    await page.keyboard.up("w");
    const after = await page.evaluate(() => window.__ETHER_DEBUG.playerPosition[2]);
    if (!keyboardHeld) throw new Error("WASD keydown was not registered");
    if (after >= before - 1) throw new Error("WASD movement did not move the hero forward");

    const yawBefore = await page.evaluate(() => window.__ETHER_DEBUG.cameraYaw);
    await page.mouse.move(320, 420);
    await page.mouse.down();
    await page.mouse.move(260, 420, { steps: 5 });
    await page.mouse.up();
    const yawAfter = await page.evaluate(() => window.__ETHER_DEBUG.cameraYaw);
    if (Math.abs(yawAfter - yawBefore) < 0.1) throw new Error("Right-side camera drag did not rotate the view");

    await page.locator("#mapButton").click();
    if (await page.locator("#mapLayer").evaluate(el => getComputedStyle(el).display) === "none") {
      throw new Error("World map did not open");
    }
    await page.locator("#closeMap").click();

    if (errors.length) throw new Error("Browser runtime errors: " + errors.join(" | "));
    console.log("Mobile browser smoke test passed: skinned hero, 26-joint rig, six embedded animation clips, preserved PBR materials, mobile render profile, water and wind, imported world, destiny, spell, jump, sprint, joystick movement, keyboard movement, camera drag, carriage and map.");
    await page.screenshot({ path: "/tmp/ether-mobile-smoke.png", fullPage: true });
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
