"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs/promises");
const path = require("node:path");

// Yerel tarayıcıda dört görünümü ölçer ve sonuçları özel kanıt dizinine yazar.
async function run() {
    const { chromium } = require(process.env.SMARTRESIDENCE_PLAYWRIGHT);
    const axe = require(process.env.SMARTRESIDENCE_AXE);
    const origin = process.env.ASPNETCORE_URLS;
    assert.equal(new URL(origin).hostname, "127.0.0.1");
    const browser = await chromium.launch({ executablePath: process.env.SMARTRESIDENCE_EDGE, headless: true });
    const reports = [];
    try {
        async function open(viewport) {
            const context = await browser.newContext({ viewport, reducedMotion: "reduce" });
            await context.addInitScript({ content: axe.source });
            await context.route("**/*", route => new URL(route.request().url()).origin === origin ? route.continue() : route.abort());
            return context.newPage();
        }

        async function report(page, name) {
            const value = await page.evaluate(() => axe.run({
                runOnly: { type: "tag", values: ["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"] }
            }));
            const manualReview = [];
            for (const item of value.incomplete) {
                const nodes = [];
                for (const node of item.nodes) {
                    const selector = node.target.length === 1 && node.target[0];
                    const locator = typeof selector === "string" ? page.locator(selector) : null;
                    const sample = locator && await locator.count() === 1
                        ? await locator.evaluate(element => {
                            element.scrollIntoView({ block: "center", inline: "center" });
                            const bounds = element.getBoundingClientRect();
                            const point = document.elementFromPoint(bounds.x + bounds.width / 2, bounds.y + bounds.height / 2);
                            const visibleAtCenter = point === element || element.contains(point);
                            const foreground = getComputedStyle(element).color;
                            for (let parent = element; parent; parent = parent.parentElement) {
                                const style = getComputedStyle(parent);
                                if (style.backgroundImage !== "none") break;
                                if (style.backgroundColor.startsWith("rgb("))
                                    return { foreground, background: style.backgroundColor, visibleAtCenter };
                                if (style.backgroundColor !== "rgba(0, 0, 0, 0)") break;
                            }
                            return { foreground, background: null, visibleAtCenter };
                        }) : null;
                    nodes.push({ target: node.target, summary: node.failureSummary, sample });
                }
                manualReview.push({ id: item.id, nodes });
            }
            const result = { name, passed: value.passes.length, incomplete: value.incomplete.map(item => item.id),
                violations: value.violations.map(item => ({ id: item.id, impact: item.impact })) };
            reports.push({ ...result, manualReview });
            console.log("Erişilebilirlik: " + JSON.stringify(result));
        }

        async function signIn(page, username, password) {
            await page.goto(origin + "/Account/Login");
            await page.locator("#Username").fill(username);
            await page.locator("#Password").fill(password);
            const [response] = await Promise.all([
                page.waitForResponse(result => result.request().method() === "POST" &&
                    new URL(result.url()).pathname === "/Account/Login"),
                page.getByRole("button", { name: "Giriş yap", exact: true }).click()
            ]);
            assert.equal(response.status(), 302, "Sentetik giriş yönlendirilmedi.");
            await page.waitForURL(/\/(Admin|Resident)\//, { waitUntil: "domcontentloaded" });
        }

        const admin = await open({ width: 1440, height: 960 });
        await admin.goto(origin + "/Account/Login");
        await report(admin, "giris-acik");
        await admin.getByLabel("Kullanıcı adı").fill("ornek-yonetici-01");
        await admin.locator("#Password").fill("sentetik-gecersiz-parola");
        await admin.getByRole("button", { name: "Giriş yap", exact: true }).click();
        await admin.getByRole("alert").filter({ hasText: "Kullanıcı adı veya parola geçersiz." }).waitFor();
        await signIn(admin, "ornek-yonetici-01", process.env.Demo__AdminPassword);
        await admin.keyboard.press("Tab");
        assert.equal(await admin.locator(".skip-link").evaluate(element => document.activeElement === element), true);
        await admin.keyboard.press("Enter");
        assert.equal(await admin.locator("main").evaluate(element => document.activeElement === element), true);
        assert.equal(await admin.locator("main h1").count(), 1);
        assert.ok(await admin.locator(".chart-panel canvas[aria-label]").count() > 0);
        assert.ok(await admin.locator(".chart-panel table th[scope=col]").count() > 0);
        await admin.locator("#theme-mode").selectOption("dark");
        await admin.waitForFunction(() => document.documentElement.dataset.theme === "dark");
        await report(admin, "pano-koyu");
        await admin.goto(origin + "/Admin/Documents");
        assert.equal(await admin.getByLabel("PDF dosyası").count(), 1);
        await report(admin, "belge-formu");
        // Başlangıçtaki 1440 CSS pikselin yarısı, %200 yakınlaştırmadaki düzen alanını sınar.
        await admin.setViewportSize({ width: 720, height: 960 });
        assert.equal(await admin.evaluate(() => document.documentElement.scrollWidth), 720);

        const resident = await open({ width: 390, height: 900 });
        await signIn(resident, "ornek-sakin-01-1", process.env.Demo__ResidentPassword);
        await resident.locator("#culture-mode").selectOption("ar-EG");
        await resident.waitForFunction(() => document.documentElement.lang === "ar-EG");
        assert.equal(await resident.locator("html").getAttribute("dir"), "rtl");
        await report(resident, "sakin-rtl-mobil");
        const menu = resident.locator("[data-menu]");
        await menu.focus();
        await resident.keyboard.press("Enter");
        assert.equal(await resident.locator("[data-main-shell]").evaluate(element => element.inert), true);
        await resident.keyboard.press("Escape");
        assert.equal(await menu.evaluate(element => element === document.activeElement), true);
        assert.equal(await resident.evaluate(() => matchMedia("(prefers-reduced-motion: reduce)").matches), true);
        await resident.setViewportSize({ width: 320, height: 900 });
        assert.equal(await resident.evaluate(() => document.documentElement.scrollWidth), 320);
        console.log("PASS: İçeriğe geç, alternatif grafik tablosu, RTL klavye, odak dönüşü ve 320 piksel yeniden akış.");

        const output = process.argv[2];
        await fs.mkdir(output, { recursive: true });
        await fs.writeFile(path.join(output, "axe-results.json"), JSON.stringify({ version: axe.version, reports }, null, 2));
        assert.ok(reports.every(report => report.violations.length === 0));
    } finally {
        await browser.close();
    }
}

run().catch(error => { console.error(error.message); process.exitCode = 1; });
