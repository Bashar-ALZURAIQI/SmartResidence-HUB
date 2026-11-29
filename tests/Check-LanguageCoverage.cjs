"use strict";

const assert = require("node:assert/strict");
const { mkdir } = require("node:fs/promises");
const path = require("node:path");

async function run() {
    const { chromium } = require(process.env.SMARTRESIDENCE_PLAYWRIGHT);
    const origin = new URL(process.env.ASPNETCORE_URLS);
    assert.equal(origin.hostname, "127.0.0.1");
    const output = process.argv[2];
    await mkdir(output, { recursive: true });
    const browser = await chromium.launch({ executablePath: process.env.SMARTRESIDENCE_EDGE });
    try {
        async function enter(width, username, password) {
            const page = await browser.newPage({ viewport: { width, height: 960 } });
            await page.route("**/*", route => new URL(route.request().url()).origin === origin.origin
                ? route.continue() : route.abort());
            await page.goto(origin + "Account/Login");
            await page.locator("#Username").fill(username);
            await page.locator("#Password").fill(password);
            await page.getByRole("button", { name: "Giriş yap", exact: true }).click();
            await page.waitForURL(/\/(Admin|Resident)\//);
            return page;
        }

        async function select(page, locale) {
            const before = page.url();
            const theme = await page.locator("html").getAttribute("data-theme");
            assert.equal(await page.locator(".language-picker").getByRole("button").count(), 0);
            await page.locator("#culture-mode").selectOption(locale);
            await page.waitForFunction(value => document.documentElement.lang === value, locale);
            assert.equal(page.url(), before);
            assert.equal(await page.locator("html").getAttribute("data-theme"), theme);
            assert.equal(await page.locator("html").getAttribute("dir"), locale === "ar-EG" ? "rtl" : "ltr");
        }

        const site = Number(process.env.SR_TEST_SITE);
        assert.ok(Number.isSafeInteger(site) && site > 0);
        const siteQuery = "?siteId=" + site;
        const adminRoutes = [
            ...["dashboard", "sites", "blocks", "units", "residents", "dues", "payments", "expenses",
                "tariffs", "maintenance", "announcements", "reports"].map(name => "/Admin/Workspace/" + name + siteQuery),
            ...["Staff", "Contracts", "Documents", "Users", "Settings", "Audit"].map(name => "/Admin/" + name + siteQuery),
            "/Notifications" + siteQuery, "/Account/Password"
        ];
        const admin = await enter(1440, "ornek-yonetici-01", process.env.Demo__AdminPassword);
        const resident = await enter(390, "ornek-sakin-01-1", process.env.Demo__ResidentPassword);
        await admin.locator("#theme-mode").selectOption("dark");
        const titles = new Map();
        for (const locale of ["tr-TR", "en-US", "ar-EG"]) {
            await select(admin, locale);
            await select(resident, locale);
            for (const route of adminRoutes) {
                const response = await admin.goto(origin.origin + route);
                assert.equal(response.status(), 200, route);
                assert.equal(await admin.locator("html").getAttribute("lang"), locale, route);
                const heading = (await admin.locator("main h1").textContent()).trim();
                if (locale === "tr-TR") titles.set(route, heading);
                else if (locale === "en-US") assert.notEqual(heading, titles.get(route), route);
                else assert.match(heading, /\p{Script=Arabic}/u, route);
            }
            await admin.goto(origin.origin + adminRoutes[0] + "&fromDate=2026-01-01&toDate=2026-12-31");
            await admin.screenshot({ path: path.join(output, locale + "-yonetici.png") });
            await resident.goto(origin.origin + "/Resident/Portal");
            const welcome = await resident.locator("main h1").textContent();
            assert.match(welcome, { "tr-TR": /Hoş geldiniz/, "en-US": /Welcome/, "ar-EG": /\p{Script=Arabic}/u }[locale]);
            assert.equal(await resident.evaluate(() => document.documentElement.scrollWidth), 390);
            await resident.screenshot({ path: path.join(output, locale + "-sakin-mobil.png") });
            console.log("PASS: " + locale + " yönetici ekranları ve mobil sakin portalı.");
        }
        await select(admin, "tr-TR");
        await select(resident, "tr-TR");
        console.log("PASS: Her iki rol Arapçadan Türkçeye döndü.");
    } finally {
        await browser.close();
    }
}

run().catch(error => { console.error(error.message); process.exitCode = 1; });
