"use strict";

const assert = require("node:assert/strict");
const { mkdir, writeFile } = require("node:fs/promises");
const path = require("node:path");
const { performance } = require("node:perf_hooks");

async function measure() {
    const { request } = require(process.env.SMARTRESIDENCE_PLAYWRIGHT);
    const origin = new URL(process.env.ASPNETCORE_URLS);
    assert.equal(origin.hostname, "127.0.0.1");
    assert.equal(origin.protocol, "http:");
    assert.ok(origin.port && origin.port !== "5094", "Ayrı test portu gerekir.");
    assert.match(process.env.SMARTRESIDENCE_LOCAL_DATABASE ?? "", /^SmartResidenceDB_Isolated_[a-zA-Z0-9_]{1,48}$/);
    const site = Number(process.env.SR_TEST_SITE);
    assert.ok(Number.isSafeInteger(site) && site > 0, "Geçerli sentetik site gerekir.");
    const output = path.resolve(process.argv[2]);
    const admin = await request.newContext({ baseURL: origin.origin, maxRedirects: 0, timeout: 30000 });
    const resident = await request.newContext({ baseURL: origin.origin, maxRedirects: 0, timeout: 30000 });

    async function login(client, username, password) {
        assert.ok(password, "Yerel sentetik parola gerekir.");
        const form = await client.get("/Account/Login");
        const token = (await form.text()).match(/name="__RequestVerificationToken"[^>]*value="([^"]+)"/)?.[1];
        await form.dispose();
        assert.ok(token, "Giriş formu belirteci bulunamadı.");
        const result = await client.post("/Account/Login", {
            form: { Username: username, Password: password, __RequestVerificationToken: token }
        });
        assert.equal(result.status(), 302, "Sentetik giriş başarısız.");
        await result.dispose();
    }

    const reports = "/Admin/Workspace/reports?siteId=" + site + "&report=Expenses";
    const routes = [
        ["pano", admin, "/Admin/Workspace/dashboard?siteId=" + site, "text/html"],
        ["rapor", admin, reports, "text/html"],
        ["aidat", admin, "/Admin/Workspace/dues?siteId=" + site, "text/html"],
        ["sakin-borc", resident, "/Resident/Portal", "text/html"],
        ["bildirim", admin, "/Notifications?siteId=" + site, "text/html"],
        ["pdf", admin, reports + "&download=pdf", "application/pdf"],
        ["excel", admin, reports + "&download=xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"]
    ];

    function summarize(samples) {
        const times = samples.map(sample => sample.ms).sort((a, b) => a - b);
        const percentile = p => Number(times[Math.ceil(times.length * p) - 1].toFixed(1));
        const errors = samples.length - samples.filter(sample => sample.success).length;
        return { requests: samples.length, errors, errorPercent: 100 * errors / samples.length,
            average: Number((times.reduce((a, b) => a + b, 0) / times.length).toFixed(1)),
            p50: percentile(.50), p95: percentile(.95), p99: percentile(.99) };
    }

    async function sample([name, client, route, type]) {
        const start = performance.now();
        let status = 0;
        let success = false;
        try {
            const response = await client.get(route);
            status = response.status();
            success = status === 200 && (response.headers()["content-type"] || "").startsWith(type);
            await response.dispose();
        } catch (error) {
            if (!(error instanceof Error)) throw error;
        }
        return { name, status, success, ms: performance.now() - start };
    }

    try {
        await login(admin, "ornek-yonetici-01", process.env.Demo__AdminPassword);
        await login(resident, "ornek-sakin-01-1", process.env.Demo__ResidentPassword);
        const warmup = await Promise.all(routes.map(sample));
        assert.ok(warmup.every(result => result.success), "Hazırlık rotalarından biri başarısız.");
        const runs = [];
        for (const clients of [1, 5, 10, 25, 50]) {
            const began = performance.now();
            const workers = Array.from({ length: clients }, async (_, worker) => {
                const samples = [];
                for (let round = 0; round < routes.length; round++)
                    samples.push(await sample(routes[(round + worker) % routes.length]));
                return samples;
            });
            const results = (await Promise.all(workers)).flat();
            const run = { clients, elapsedMs: Math.round(performance.now() - began), ...summarize(results),
                routes: Object.fromEntries(routes.map(([name]) => [name, summarize(results.filter(r => r.name === name))])),
                failures: results.filter(r => !r.success).map(({ name, status }) => ({ name, status })) };
            runs.push(run);
            console.log(JSON.stringify(run));
            if (run.errorPercent > 5 || run.p95 > 15000) break;
        }
        await mkdir(path.dirname(output), { recursive: true });
        await writeFile(output, JSON.stringify(runs, null, 2) + "\n");
        if (runs.some(run => run.errors > 0)) process.exitCode = 1;
    } finally {
        await admin.dispose();
        await resident.dispose();
    }
}

measure().catch(error => {
    console.error(error.message);
    process.exitCode = 1;
});
