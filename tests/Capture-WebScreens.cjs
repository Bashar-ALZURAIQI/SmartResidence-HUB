"use strict";

const assert = require("node:assert/strict");
const path = require("node:path");
const { mkdir } = require("node:fs/promises");

// Bu araç yalnızca test sunucusuna istek gönderir, dış kaynakları engeller.
async function capture() {
    const { chromium } = require(process.env.SMARTRESIDENCE_PLAYWRIGHT);
    const origin = process.env.ASPNETCORE_URLS;
    const output = process.argv[2];
    await mkdir(output, { recursive: true });

    const browser = await chromium.launch({ executablePath: process.env.SMARTRESIDENCE_EDGE, headless: true });
    try {
        let externalRequests = 0;
        async function pageFor(viewport) {
            const context = await browser.newContext({ viewport, locale: "tr-TR" });
            await context.route("**/*", async route => {
                if (new URL(route.request().url()).origin === origin) {
                    await route.continue();
                } else {
                    externalRequests++;
                    await route.abort();
                }
            });
            return context.newPage();
        }

        async function signIn(page, username, password) {
            await page.getByLabel("Kullanıcı adı").fill(username);
            await page.locator("#Password").fill(password);
            await page.getByRole("button", { name: "Giriş yap" }).click();
        }

        const admin = await pageFor({ width: 1440, height: 1000 });
        await admin.goto(origin + "/Account/Login");
        await admin.getByRole("heading", { name: "Hesabınıza giriş yapın" }).waitFor();
        await admin.screenshot({ path: path.join(output, "giris.png") });
        await signIn(admin, "ornek-yonetici-01", process.env.Demo__AdminPassword);
        await admin.getByRole("heading", { name: "Genel bakış" }).waitFor();
        await admin.waitForFunction(() => {
            const canvases = [...(document.querySelector(".chart-grid")?.querySelectorAll("canvas") ?? [])];
            return canvases.length === 3 && canvases.every(canvas => window.Chart?.getChart(canvas));
        });
        await admin.locator(".chart-disclosure > summary").click();
        await admin.waitForFunction(() => {
            const canvases = [...document.querySelectorAll(".chart-grid canvas")];
            return canvases.length === 8 && canvases.every(canvas => window.Chart?.getChart(canvas));
        });
        assert.equal(await admin.getByRole("button", { name: "Menü", exact: true }).isVisible(), false);
        await admin.screenshot({ path: path.join(output, "yonetici.png"), fullPage: true, animations: "disabled" });
        await admin.getByRole("link", { name: "Raporlar" }).click();
        await admin.getByRole("heading", { name: "Borçlu bağımsız bölümler" }).waitFor();
        await admin.screenshot({ path: path.join(output, "rapor.png"), fullPage: true });

        const resident = await pageFor({ width: 430, height: 932 });
        await resident.goto(origin + "/Account/Login");
        await signIn(resident, "ornek-sakin-01-1", process.env.Demo__ResidentPassword);
        await resident.getByRole("heading", { name: "Hoş geldiniz" }).waitFor();
        assert.equal(await resident.locator("body").evaluate(body => body.scrollWidth <= innerWidth), true);
        await resident.getByRole("button", { name: "Menü", exact: true }).click();
        await resident.getByRole("link", { name: "Bağımsız bölümüm" }).waitFor();
        await resident.keyboard.press("Escape");
        await resident.screenshot({ path: path.join(output, "sakin-mobil.png") });

        assert.equal(externalRequests, 0, "Dış kaynak isteği gözlendi.");
        console.log("PASS: Edge ile iki rol, sekiz Chart.js grafiği, rapor, mobil menü ve sıfır harici ağ isteği.");
    } finally {
        await browser.close();
    }
}

capture().catch(error => {
    console.error(error.stack);
    process.exitCode = 1;
});
