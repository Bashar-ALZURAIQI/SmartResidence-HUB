"use strict";

const assert = require("node:assert/strict");
const path = require("node:path");
const fs = require("node:fs/promises");
const { randomUUID } = require("node:crypto");

// Yalnızca yerel sentetik uygulama ve dosyaları doğrulanır.
async function run() {
    const { chromium } = require(process.env.SMARTRESIDENCE_PLAYWRIGHT);
    const origin = process.env.ASPNETCORE_URLS;
    const output = process.argv[2];
    const site = process.env.SR_TEST_SITE;
    const alternate = process.env.SR_TEST_ALTERNATE;
    const unit = process.env.SR_TEST_UNIT;
    await fs.mkdir(output, { recursive: true });
    const browser = await chromium.launch({ executablePath: process.env.SMARTRESIDENCE_EDGE, headless: true });
    const violations = [];
    const timings = [];
    let external = 0;
    async function session(width, height) {
        const ctx = await browser.newContext({ viewport: { width, height }, colorScheme: "light", locale: "tr-TR", reducedMotion: "reduce" });
        await ctx.route("**/*", route => {
            if (new URL(route.request().url()).origin === origin) return route.continue();
            external++;
            return route.abort();
        });
        await ctx.addInitScript(() => {
            window.srCsp = [];
            document.addEventListener("securitypolicyviolation", event => window.srCsp.push([event.violatedDirective, event.sourceFile, event.lineNumber].join("|")));
        });
        return ctx.newPage();
    }
    async function visit(page, route) {
        const response = await page.goto(origin + route, { waitUntil: "load" });
        assert.equal(response.status(), 200, route);
        violations.push(...await page.evaluate(() => window.srCsp));
        assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), true, route);
    }
    async function login(page, role) {
        const resident = role === "resident";
        await visit(page, "/Account/Login");
        await page.locator("#Username").fill(resident ? "ornek-sakin-01-1" : "ornek-yonetici-01");
        await page.locator("#Password").fill(resident ? process.env.Demo__ResidentPassword : process.env.Demo__AdminPassword);
        await page.getByRole("button", { name: "Giriş yap" }).click();
        await page.waitForURL(resident ? "**/Resident/Portal*" : "**/Admin/Workspace/dashboard*");
    }
    async function photo(page, name, fullPage = false) {
        await page.screenshot({ path: path.join(output, name + ".png"), fullPage, caret: "initial" });
    }
    const adminPath = section => "/Admin/Workspace/" + section + "?siteId=" + site;
    try {
        const admin = await session(1440, 1000);
        await visit(admin, "/Account/Login");
        await photo(admin, "01-giris");
        await login(admin, "admin");
        let auditRoute;
        if (process.env.SR_TEST_AUDIT_MARKER) {
            auditRoute = "/Admin/Audit?siteId=" + site + "&entity=Expense";
            await visit(admin, auditRoute);
            assert.equal(await admin.locator("main tbody tr").count(), 20);
            assert.equal(await admin.getByText(process.env.SR_TEST_AUDIT_MARKER).count(), 0);
            await admin.getByRole("link", { name: "Sonraki", exact: true }).click();
            assert.equal(new URL(admin.url()).searchParams.get("pageNo"), "2");
            await visit(admin, auditRoute + "&search=950025");
            assert.equal(await admin.locator("main tbody tr").count(), 1);
            assert.match(await admin.locator("main tbody").textContent(), /950025/);
            await photo(admin, "denetim-masaustu");
            await visit(admin, auditRoute + "&from=2001-01-01&to=2001-01-31");
            assert.match(await admin.locator("main").textContent(), /Gösterilecek işlem yok/);
            const outOfScope = "/Admin/Audit?siteId=" + alternate + "&entity=Expense&search=950025";
            await visit(admin, outOfScope);
            assert.equal(await admin.locator("main tbody tr").count(), 0);
            console.log("PASS: Denetim zamanı, arama, sayfalama, güvenli özet ve site sınırı.");
        }
        if (process.env.SR_TEST_SETTINGS === "1") {
            const settings = "/Admin/Settings?siteId=" + site;
            await visit(admin, settings);
            const form = admin.locator("section.entry form");
            const originalName = await form.locator("#SiteName").inputValue();
            const originalFee = await form.locator("#DailyFee").inputValue();
            const originalLimit = await form.locator("#UploadMb").inputValue();
            const originalMaintenance = await form.locator("#MaintenanceNotices").isChecked();
            try {
                await form.locator("#SiteName").fill(originalName + " Test");
                await form.locator("#DailyFee").fill("1,234");
                await form.getByRole("button", { name: "Kaydet" }).click();
                assert.match(await admin.getByRole("alert").textContent(), /kuruş/);
                await form.locator("#DailyFee").fill("0,25");
                await form.locator("#UploadMb").fill("1");
                await form.locator("#MaintenanceNotices").uncheck();
                await form.getByRole("button", { name: "Kaydet" }).click();
                assert.match(await admin.getByRole("status").textContent(), /kaydedildi/);
                assert.equal(await form.locator("#DailyFee").inputValue(), "0,25");
                assert.match(await admin.locator("#late-fee-note").textContent(), /3 gecikmiş aidat/);
                await photo(admin, "ayarlar-masaustu");
                await visit(admin, "/Admin/Documents?siteId=" + site);
                assert.match(await admin.locator("#upload-limit").textContent(), /1 MB/);
                const upload = admin.locator("form[enctype='multipart/form-data']");
                await upload.getByLabel("PDF dosyası").setInputFiles({
                    name: "sinir.pdf", mimeType: "application/pdf", buffer: Buffer.alloc(1024 * 1024 + 1)
                });
                await upload.getByRole("button", { name: "Yükle" }).click();
                assert.match(await admin.getByRole("alert").textContent(), /yukleme siniri|yükleme sınırı/);
            } finally {
                await visit(admin, settings);
                await form.locator("#SiteName").fill(originalName);
                await form.locator("#DailyFee").fill(originalFee);
                await form.locator("#UploadMb").fill(originalLimit);
                await form.locator("#MaintenanceNotices").setChecked(originalMaintenance);
                await form.getByRole("button", { name: "Kaydet" }).click();
            }
            console.log("PASS: Site ayarı, kuruş doğrulaması, K7 eşiği ve belge sınırı.");
        }
        if (process.env.SR_TEST_MANAGED_RESIDENT) {
            const manage = "/Admin/Users?siteId=" + site;
            await visit(admin, manage);
            const editor = admin.locator("section.entry form");
            const username = "sentetik-" + randomUUID();
            const initial = randomUUID();
            const changed = randomUUID();
            const reset = randomUUID();
            await editor.locator("#Username").fill(username);
            await editor.locator("#ResidentId").selectOption(process.env.SR_TEST_MANAGED_RESIDENT);
            await editor.locator("#NewPassword").fill(initial);
            await editor.locator("#RepeatPassword").fill(initial);
            await editor.evaluate(form => {
                const unexpected = document.createElement("input");
                unexpected.type = "hidden";
                unexpected.name = "Role";
                unexpected.value = "SiteAdministrator";
                form.appendChild(unexpected);
            });
            await Promise.all([
                admin.waitForURL(url => url.searchParams.has("id")),
                editor.getByRole("button", { name: "Kaydet" }).click()
            ]);
            const edit = admin.url();
            const outside = new URL(edit);
            outside.searchParams.set("siteId", alternate);
            assert.equal((await admin.request.get(outside.href)).status(), 404);
            const self = new URL(edit);
            self.searchParams.set("id", process.env.SR_TEST_MANAGING_ADMIN);
            const selfUpdate = await admin.request.post(self.href, { maxRedirects: 0, form: {
                __RequestVerificationToken: await editor.locator("input[name=__RequestVerificationToken]").inputValue(),
                Username: username, ResidentId: process.env.SR_TEST_MANAGED_RESIDENT, Active: "false"
            } });
            assert.match(selfUpdate.headers().location, /Denied/);
            const managed = await session(390, 900);
            const otherSession = await session(1024, 768);
            async function signManaged(page, password) {
                await visit(page, "/Account/Login");
                await page.locator("#Username").fill(username);
                await page.locator("#Password").fill(password);
                await Promise.all([page.waitForURL("**/Resident/Portal**"), page.locator(".login-form-zone form button[type=submit]").click()]);
            }
            await signManaged(managed, initial);
            await signManaged(otherSession, initial);
            const blocked = await managed.request.get(origin + manage, { maxRedirects: 0 });
            assert.match(blocked.headers().location, /Denied/);
            await visit(managed, "/Account/Password");
            await managed.locator("#CurrentPassword").fill(initial);
            await managed.locator("#NewPassword").fill(changed);
            await managed.locator("#RepeatPassword").fill(changed);
            await Promise.all([managed.waitForURL("**/Account/Login"), managed.getByRole("button", { name: "Parolayı değiştir" }).click()]);
            const portal = origin + "/Resident/Portal";
            assert.match((await otherSession.request.get(portal, { maxRedirects: 0 })).headers().location, /Login/);
            await signManaged(managed, changed);
            await editor.locator("#NewPassword").fill(reset);
            await editor.locator("#RepeatPassword").fill(reset);
            await editor.getByRole("button", { name: "Kaydet" }).click();
            assert.match((await managed.request.get(portal, { maxRedirects: 0 })).headers().location, /Login/);
            await signManaged(managed, reset);
            await editor.locator("#Active").selectOption("false");
            await editor.getByRole("button", { name: "Kaydet" }).click();
            assert.match((await managed.request.get(portal, { maxRedirects: 0 })).headers().location, /Login/);
            await photo(admin, "kullanicilar-masaustu");
            console.log("PASS: Sakin hesabı, rol sınırı, site izolasyonu, parola değişimi, yerel sıfırlama ve oturum iptali.");
        }
        let news;
        if (process.env.SR_TEST_NEWS) {
            news = "/Notifications?siteId=" + site + "&kind=News&sourceId=" + process.env.SR_TEST_NEWS + "&occurrence=0";
            await visit(admin, news);
            assert.match(await admin.locator("main").textContent(), /Bildirim içeriği/);
            const form = admin.locator("main form[method='post']");
            const action = new URL(await form.getAttribute("action"), origin);
            const read = () => admin.request.post(action.href, { maxRedirects: 0, form: {
                __RequestVerificationToken: token
            } });
            const token = await form.locator("input[name=__RequestVerificationToken]").inputValue();
            const marks = await Promise.all([read(), read()]);
            assert.ok(marks.every(response => response.status() === 302));
            await visit(admin, news);
            assert.equal(await admin.getByText("Okundu", { exact: true }).count(), 1);
            const wrongSite = new URL(origin + news);
            wrongSite.searchParams.set("siteId", alternate);
            assert.equal((await admin.request.get(wrongSite.href)).status(), 404);
            await visit(admin, "/Notifications?siteId=" + site + "&unread=true");
            assert.equal(await admin.locator("a[href*='sourceId=" + process.env.SR_TEST_NEWS + "&']").count(), 0);
            await photo(admin, "bildirimler-masaustu");
            console.log("PASS: Bildirim ayrıntısı, site sınırı, eşzamanlı okundu ve okunmamış filtresi.");
        }
        let staffUrl;
        if (process.env.SR_TEST_STAFF_REQUEST) {
            await visit(admin, "/Admin/Staff?siteId=" + site);
            const editor = admin.locator("section.entry form");
            const name = "Sentetik personel " + Date.now();
            await editor.locator("#FullName").fill(name);
            await editor.locator("#Specialization").fill("Elektrik");
            await Promise.all([
                admin.waitForURL(url => url.searchParams.has("id")),
                editor.getByRole("button", { name: "Kaydet" }).click()
            ]);
            staffUrl = admin.url();
            const id = new URL(staffUrl).searchParams.get("id");
            const requestId = process.env.SR_TEST_STAFF_REQUEST;
            const maintenance = "/Admin/Workspace/maintenance?siteId=" + site + "&recordId=" + requestId;
            await visit(admin, maintenance);
            const editRequest = admin.locator("section.entry form[method='post']");
            const token = await editRequest.locator("input[name=__RequestVerificationToken]").inputValue();
            for (const status of ["InProgress", "Closed"]) {
                const response = await admin.request.post(origin + maintenance, { maxRedirects: 0, form: {
                    __RequestVerificationToken: token, Operation: "maintenance", ItemId: requestId,
                    "Input[status]": status, "Input[priority]": "Normal", "Input[staff]": id,
                    "Input[resolution]": "Sentetik bakım doğrulaması"
                } });
                assert.equal(response.status(), 302);
                assert.doesNotMatch(response.headers().location, /Denied/);
                await visit(admin, new URL(staffUrl).pathname + new URL(staffUrl).search);
                const cells = admin.getByRole("row").filter({ hasText: name }).getByRole("cell");
                assert.equal(await cells.nth(status === "Closed" ? 5 : 3).textContent(), "1");
                if (status === "Closed") assert.match(await cells.nth(6).textContent(), /\(1 ölçüm\)/);
            }
            await editor.locator("#Specialization").fill("Mekanik");
            await editor.locator("#Active").selectOption("false");
            await editor.getByRole("button", { name: "Kaydet" }).click();
            const saved = admin.getByRole("row").filter({ hasText: name });
            assert.match(await saved.textContent(), /Mekanik\s*Pasif/);
            await photo(admin, "personel-masaustu");
            const outOfScope = new URL(staffUrl);
            outOfScope.searchParams.set("siteId", alternate);
            assert.equal((await admin.request.get(outOfScope.href)).status(), 404);
            console.log("PASS: Personel kaydı, güncelleme, pasif durum, atama ve SQL performans göstergeleri.");
        }
        let contractUrl;
        if (process.env.SR_TEST_CONTRACTS === "1") {
            const contracts = "/Admin/Contracts?siteId=" + site;
            let attachment;
            if (process.env.SR_TEST_DOCUMENTS === "1") {
                const exportUrl = origin + "/Admin/Workspace/reports?siteId=" + site + "&report=Expenses&download=pdf";
                const pdf = await admin.request.get(exportUrl);
                assert.equal(pdf.status(), 200);
                await visit(admin, "/Admin/Documents?siteId=" + site);
                const uploader = admin.locator("form[enctype='multipart/form-data']");
                await uploader.locator("#Type").selectOption("Contract");
                const name = "sentetik-sozlesme-" + Date.now() + ".pdf";
                await uploader.getByLabel("PDF dosyası").setInputFiles({ name, mimeType: "application/pdf", buffer: await pdf.body() });
                await uploader.getByRole("button", { name: "Yükle" }).click();
                const link = admin.getByRole("row").filter({ hasText: name }).getByRole("link", { name: "İndir" });
                attachment = new URL(await link.getAttribute("href"), origin).searchParams.get("id");
                assert.match(attachment, /^\d+$/);
            }
            await visit(admin, contracts);
            const editor = admin.locator("section.entry form");
            const relation = await editor.locator("#RelationId option").nth(1).getAttribute("value");
            const date = offset => new Date(Date.now() + 3 * 3600000 + offset * 86400000).toISOString().slice(0, 10);
            await editor.locator("#RelationId").selectOption(relation);
            await editor.locator("#Start").fill(date(-1));
            await editor.locator("#End").fill(date(7));
            await editor.locator("#Status").selectOption("Active");
            if (attachment) await editor.locator("#DocumentId").selectOption(attachment);
            await editor.locator("#Notes").fill("Sentetik sözleşme");
            await Promise.all([
                admin.waitForURL(url => url.searchParams.has("id")),
                editor.getByRole("button", { name: "Kaydet" }).click()
            ]);
            contractUrl = admin.url();
            assert.ok(await admin.getByText("Bitiş yaklaşıyor", { exact: true }).count() > 0);
            if (attachment) assert.equal(await editor.locator("#DocumentId").inputValue(), attachment);
            const revision = await editor.locator("#Revision").inputValue();
            await editor.locator("#Status").selectOption("Ended");
            await editor.getByRole("button", { name: "Kaydet" }).click();
            assert.match(await editor.locator("#Revision").inputValue(), /^0x/);
            assert.notEqual(await editor.locator("#Revision").inputValue(), revision);
            const history = admin.locator("section.table-panel").filter({ has: admin.getByRole("heading", { name: "Sözleşme geçmişi" }) });
            assert.match(await history.textContent(), /Sona erdi/);
            const stale = await admin.request.post(contractUrl, {
                maxRedirects: 0, form: {
                    __RequestVerificationToken: await editor.locator("input[name=__RequestVerificationToken]").inputValue(),
                    RelationId: relation, Start: date(-1), End: date(7),
                    Type: "Lease", Status: "Active", Revision: revision
                }
            });
            assert.equal(stale.status(), 409);
            const race = {
                __RequestVerificationToken: await editor.locator("input[name=__RequestVerificationToken]").inputValue(),
                RelationId: relation, Start: date(-1), End: date(7), Type: "Lease", Status: "Ended",
                Revision: await editor.locator("#Revision").inputValue(), DocumentId: attachment ?? ""
            };
            const saves = await Promise.all([1, 2].map(() => admin.request.post(contractUrl, { maxRedirects: 0, form: race })));
            assert.deepEqual(saves.map(response => response.status()).sort(), [302, 409]);
            await photo(admin, "sozlesme-masaustu");
            const moved = new URL(contractUrl);
            moved.searchParams.set("siteId", alternate);
            assert.equal((await admin.request.get(moved.href)).status(), 404);
            console.log("PASS: Sözleşme açma, bitiş uyarısı, güncelleme, geçmiş ve site sınırı.");
        }
        let uploadedDocument;
        if (process.env.SR_TEST_DOCUMENTS === "1") {
            const reportResponse = await admin.request.get(origin + "/Admin/Workspace/reports?siteId=" + site + "&report=Expenses&download=pdf");
            assert.equal(reportResponse.status(), 200);
            const pdfBytes = await reportResponse.body();
            const documents = "/Admin/Documents?siteId=" + site;
            await visit(admin, documents);
            const upload = admin.locator("form[enctype='multipart/form-data']");
            const csrf = await upload.locator("input[name=__RequestVerificationToken]").inputValue();
            const sent = async (name, bytes) => admin.request.post(origin + documents, {
                maxRedirects: 0,
                multipart: {
                    __RequestVerificationToken: csrf,
                    Type: "Management",
                    FileUpload: { name, mimeType: "application/pdf", buffer: bytes }
                }
            });
            assert.equal((await sent("yaklasik.pdf", Buffer.from("Geçersiz sentetik dosya içeriği"))).status(), 200);
            assert.match(await (await sent("metin.txt", pdfBytes)).text(), /PDF dosyalar/);
            assert.equal((await sent("alt-dizin/dosya.pdf", pdfBytes)).status(), 400);
            assert.match(await (await sent("sinir.pdf", Buffer.alloc(10 * 1024 * 1024 + 1))).text(), /10 MB/);
            const name = "ornek-" + Date.now() + ".pdf";
            const eof = pdfBytes.lastIndexOf(Buffer.from("%%EOF"));
            assert.ok(eof > 0);
            const largePdf = Buffer.concat([pdfBytes.subarray(0, eof), Buffer.alloc(2 * 1024 * 1024, 32), pdfBytes.subarray(eof)]);
            await upload.getByLabel("PDF dosyası").setInputFiles({ name, mimeType: "application/pdf", buffer: largePdf });
            const uploadStart = Date.now();
            await upload.getByRole("button", { name: "Yükle" }).click();
            const row = admin.getByRole("row").filter({ hasText: name });
            await row.waitFor();
            console.log("Belge ölçümü: " + JSON.stringify({ bytes: largePdf.length, uploadMs: Date.now() - uploadStart }));
            uploadedDocument = await row.getByRole("link", { name: "İndir" }).getAttribute("href");
            const response = await admin.request.get(new URL(uploadedDocument, origin).href);
            assert.equal(response.status(), 200);
            assert.match(response.headers()["content-disposition"], /^attachment/);
            assert.deepEqual(await response.body(), largePdf);
            const otherSite = new URL(uploadedDocument, origin);
            otherSite.searchParams.set("siteId", alternate);
            assert.equal((await admin.request.get(otherSite.href)).status(), 404);
            await photo(admin, "belgeler-masaustu");
            await row.getByRole("button", { name: "Arşivle" }).click();
            await row.waitFor({ state: "detached" });
            assert.equal((await admin.request.get(new URL(uploadedDocument, origin).href)).status(), 404);
            console.log("PASS: Belge yükleme, imza ve boyut sınırı, ad sınırı, yetkili indirme, site kapsamı ve arşiv.");
        }
        if (process.env.SR_TEST_RECEIPT) {
            const number = process.env.SR_TEST_RECEIPT;
            await visit(admin, "/Receipt/" + number);
            assert.match(await admin.locator("h1").textContent(), new RegExp("SRH-" + number + "$"));
            await photo(admin, "makbuz-masaustu");
            const [file] = await Promise.all([
                admin.waitForEvent("download"),
                admin.getByRole("link", { name: "PDF indir" }).click()
            ]);
            assert.equal(file.suggestedFilename(), "SRH-" + number + ".pdf");
            assert.equal(await file.failure(), null);
            console.log("PASS: Edge yönetici makbuzu ve PDF indirmesi.");
        }
        if (process.env.SR_TEST_REPORT_EXPORTS === "1") {
            const reports = "/Admin/Workspace/reports";
            for (const report of ["Debt", "Monthly", "Expenses", "Maintenance"]) {
                await visit(admin, reports + "?siteId=" + site + "&report=" + report);
                for (const [label, suffix] of [["PDF indir", ".pdf"], ["Excel indir", ".xlsx"]]) {
                    const [file] = await Promise.all([
                        admin.waitForEvent("download"),
                        admin.getByRole("button", { name: label, exact: true }).click()
                    ]);
                    assert.ok(file.suggestedFilename().endsWith(suffix));
                    assert.equal(await file.failure(), null);
                }
            }
            await visit(admin, reports + "?siteId=" + alternate + "&report=Expenses");
            await admin.locator("#from").fill("2001-01-01");
            await admin.locator("#to").fill("2001-01-31");
            const [filtered] = await Promise.all([
                admin.waitForEvent("download"),
                admin.getByRole("button", { name: "Excel indir" }).click()
            ]);
            const url = new URL(filtered.url());
            assert.equal(url.searchParams.get("siteId"), alternate);
            assert.equal(url.searchParams.get("fromDate"), "2001-01-01");
            assert.equal(url.searchParams.get("toDate"), "2001-01-31");
            assert.equal(await filtered.failure(), null);
            console.log("PASS: Edge ile sekiz rapor indirmesi ve tarih/site filtreleri.");
        }
        await visit(admin, adminPath("dashboard"));
        await admin.waitForFunction(() => [...document.querySelectorAll(".chart-grid canvas")].filter(canvas => canvas.getClientRects().length).every(canvas => window.Chart?.getChart(canvas)));
        const source = await admin.locator(".priority-metrics .linked-metric").first().locator("strong").textContent();
        assert.ok(source.replace(/\s/g, "").includes(process.env.SR_TEST_TOTAL.replace(/\s/g, "")));
        const plotted = await admin.locator("canvas").first().evaluate(canvas =>
            window.Chart.getChart(canvas).data.datasets[0].data.reduce((total, value) => total + value, 0));
        const expected = Number(process.env.SR_TEST_TOTAL.replaceAll(".", "").replace(",", "."));
        assert.ok(Math.abs(plotted - expected) < .005, "Aylık grafik tahakkuk toplamı SQL kaynağıyla eşleşmedi.");
        await photo(admin, "02-yonetici", true);
        const stat = await admin.evaluate(() => {
            const nav = performance.getEntriesByType("navigation")[0];
            return { totalMs: Math.round(nav.loadEventEnd - nav.startTime), responseMs: Math.round(nav.responseStart - nav.requestStart), resources: performance.getEntriesByType("resource").length };
        });
        timings.push(stat);
        await admin.locator("#theme-mode").selectOption("dark");
        await admin.waitForFunction(() => document.documentElement.dataset.theme === "dark");
        await admin.reload();
        await admin.waitForFunction(() => document.documentElement.dataset.theme === "dark");
        await photo(admin, "11-koyu-pano", true);
        await admin.locator("#theme-mode").selectOption("system");
        await admin.emulateMedia({ colorScheme: "dark" });
        await admin.waitForFunction(() => document.documentElement.dataset.theme === "dark");
        await admin.emulateMedia({ colorScheme: "light" });
        await admin.waitForFunction(() => document.documentElement.dataset.theme === "light");
        console.log("PASS: Açık, koyu, sistem ve kalıcı tema tercihi.");

        const sections = [
            ["sites","03-siteler"], ["blocks","04-bloklar"], ["residents","05-sakinler"],
            ["dues","06-aidat"], ["payments","07-odemeler"], ["expenses","08-gider"],
            ["maintenance","09-ariza"], ["reports","10-raporlar"], ["announcements","12-duyurular"]
        ];
        for (const [section, name] of sections) {
            await visit(admin, adminPath(section) + (section === "payments" ? "&unitId=" + unit : ""));
            await photo(admin, name);
        }
        await visit(admin, adminPath("blocks"));
        const sorter = admin.locator("table[data-sortable]").first().locator("[data-sort-column]").nth(2);
        await sorter.click();
        assert.equal(await sorter.locator("..").getAttribute("aria-sort"), "ascending");
        await sorter.click();
        assert.equal(await sorter.locator("..").getAttribute("aria-sort"), "descending");
        await admin.getByRole("link", { name: "Sonraki" }).click();
        assert.match(admin.url(), /pageNo=2/);
        assert.match(await admin.locator(".table-count").first().textContent(), /toplam/);
        console.log("PASS: Tablo sıralaması ve SQL sayfalaması.");

        await visit(admin, adminPath("dashboard") + "&fromDate=2001-01-01&toDate=2001-01-31");
        const emptyCharge = await admin.locator(".priority-metrics .linked-metric").first().locator("strong").textContent();
        assert.match(emptyCharge, /0,00/);
        const badDate = await admin.request.get(origin + adminPath("dashboard") + "&fromDate=2026-12-01&toDate=2026-01-01");
        assert.equal(badDate.status(), 400);
        if (alternate) {
            await admin.locator("#topbar-site").selectOption(alternate);
            await admin.getByRole("button", { name: "Geç", exact: true }).click();
            await admin.waitForURL(url => url.searchParams.get("siteId") === alternate);
        }
        console.log("PASS: Pano kaynak toplamı, dönem doğrulaması ve yetkili site seçimi.");

        for (const width of [360,390,768,1024,1440,1920]) {
            await admin.setViewportSize({ width, height: 900 });
            await visit(admin, adminPath("dashboard"));
            await visit(admin, adminPath("payments") + "&unitId=" + unit);
        }
        console.log("PASS: 360, 390, 768, 1024, 1440 ve 1920 pikselde yatay sayfa taşması yok.");

        await admin.setViewportSize({ width: 390, height: 900 });
        await visit(admin, adminPath("dashboard"));
        await photo(admin, "mobil-pano");
        const opener = admin.getByRole("button", { name: "Menü", exact: true });
        await opener.focus();
        await admin.keyboard.press("Enter");
        assert.equal(await admin.locator("[data-menu-close]").evaluate(node => node === document.activeElement), true);
        assert.equal(await admin.locator("[data-main-shell]").evaluate(node => node.inert), true);
        await photo(admin, "mobil-menu");
        await admin.keyboard.press("Escape");
        assert.equal(await opener.evaluate(node => node === document.activeElement), true);
        console.log("PASS: Mobil menü klavye açılışı, odak ve Escape ile dönüşü.");
        await visit(admin, adminPath("payments") + "&unitId=" + unit);
        await photo(admin, "mobil-odeme");

        const resident = await session(1440, 1000);
        await login(resident, "resident");
        if (auditRoute) assert.equal((await resident.request.get(origin + auditRoute, { maxRedirects: 0 })).status(), 302);
        if (news) {
            await visit(resident, news);
            assert.equal(await resident.getByRole("button", { name: "Okundu olarak işaretle" }).count(), 1);
            const viewport = resident.viewportSize();
            await resident.setViewportSize({ width: 390, height: 900 });
            await photo(resident, "bildirimler-mobil");
            await resident.setViewportSize(viewport);
            console.log("PASS: Bildirim okundu durumu kullanıcıya özel.");
        }
        if (staffUrl) assert.equal((await resident.request.get(staffUrl, { maxRedirects: 0 })).status(), 302);
        if (process.env.SR_TEST_PHOTO_REQUEST) {
            const path = "/MaintenancePhotos/" + process.env.SR_TEST_PHOTO_REQUEST;
            await resident.setViewportSize({ width: 390, height: 900 });
            await visit(resident, path);
            const originals = await resident.evaluate(() => {
                const canvas = document.createElement("canvas");
                canvas.width = 96;
                canvas.height = 48;
                const paint = canvas.getContext("2d");
                paint.fillStyle = "#203e63";
                paint.fillRect(0, 0, 96, 48);
                paint.fillStyle = "#66c4bc";
                paint.fillRect(0, 0, 34, 48);
                return ["image/jpeg", "image/png"].map(type => canvas.toDataURL(type).split(",")[1]);
            });
            const jpeg = Buffer.from(originals[0], "base64");
            const orientation = Buffer.from("ffe1002245786966000049492a0008000000010012010300010000000600000000000000", "hex");
            const rotated = Buffer.concat([jpeg.subarray(0, 2), orientation, jpeg.subarray(2)]);
            const png = Buffer.from(originals[1], "base64");
            async function addPhoto(page, name, media, buffer) {
                await page.getByLabel("JPG veya PNG fotoğrafı").setInputFiles({ name, mimeType: media, buffer });
                await page.getByRole("button", { name: "Ekle", exact: true }).click();
            }
            await addPhoto(resident, "gecersiz.jpg", "image/jpeg", Buffer.alloc(40));
            await resident.getByRole("status").filter({ hasText: "Yalnızca geçerli JPG" }).waitFor();
            await addPhoto(resident, "ornek-yon.jpg", "image/jpeg", rotated);
            const thumbnail = resident.locator("figure img").first();
            await thumbnail.waitFor();
            const url = new URL(await thumbnail.getAttribute("src"), origin);
            const response = await resident.request.get(url.href);
            assert.equal(response.status(), 200);
            assert.equal(response.headers()["content-type"], "image/png");
            const normalized = await response.body();
            assert.equal(normalized.readUInt32BE(16), 48);
            assert.equal(normalized.readUInt32BE(20), 96);
            assert.equal(normalized.includes(Buffer.from("eXIf")), false);
            const [file] = await Promise.all([
                resident.waitForEvent("download"),
                resident.getByRole("link", { name: "İndir", exact: true }).click()
            ]);
            assert.match(file.suggestedFilename(), /^talep-\d+-fotograf-\d+\.png$/);
            assert.equal(await file.failure(), null);
            const otherRequest = new URL(url.href);
            otherRequest.pathname = "/MaintenancePhotos/" + process.env.SR_TEST_OTHER_PHOTO_REQUEST;
            assert.equal((await resident.request.get(otherRequest.href)).status(), 404);
            await visit(admin, path);
            await addPhoto(admin, "ornek.png", "image/png", png);
            await admin.locator("figure img").nth(1).waitFor();
            const previousViewport = admin.viewportSize();
            await admin.setViewportSize({ width: 1440, height: 960 });
            await photo(admin, "ariza-fotograflari-masaustu");
            await admin.setViewportSize(previousViewport);
            await resident.reload();
            assert.equal(await resident.locator("figure img").count(), 2);
            await photo(resident, "ariza-fotograflari-mobil");
            console.log("PASS: İki rolde fotoğraf yükleme, iki dosya, mobil görünüm, EXIF yönü ve talep izolasyonu.");
        }
        if (contractUrl) {
            const rejected = await resident.request.get(contractUrl, { maxRedirects: 0 });
            assert.equal(rejected.status(), 302);
            assert.match(rejected.headers().location, /Denied/);
            console.log("PASS: Sakin yönetici sözleşmesine erişemedi.");
        }
        if (uploadedDocument) {
            const rejected = await resident.request.get(new URL(uploadedDocument, origin).href, { maxRedirects: 0 });
            assert.equal(rejected.status(), 302);
            assert.match(rejected.headers().location, /Denied/);
            console.log("PASS: Sakin belge indirme uç noktasına erişemedi.");
        }
        if (process.env.SR_TEST_RECEIPT) {
            await resident.setViewportSize({ width: 390, height: 900 });
            await visit(resident, "/Receipt/" + process.env.SR_TEST_RECEIPT);
            assert.match(await resident.locator("h1").textContent(), /SRH-/);
            await photo(resident, "makbuz-mobil");
            console.log("PASS: Edge mobil sakin makbuzu.");
        }
        await visit(resident, "/Resident/Portal");
        await photo(resident, "13-sakin", true);
        await resident.setViewportSize({ width: 390, height: 900 });
        await visit(resident, "/Resident/Portal");
        await photo(resident, "mobil-sakin");
        await resident.getByRole("link", { name: "Aidatlarım", exact: true }).click();
        assert.equal(await resident.locator("#resident-dues").evaluate(node => node.open), true);
        await resident.getByRole("link", { name: "Yeni talep oluştur" }).click();
        await photo(resident, "mobil-talep");
        const anon = await session(390, 900);
        await visit(anon, "/Account/Login");
        await photo(anon, "mobil-giris");
        assert.deepEqual(violations, []);
        assert.equal(external, 0);
        if (process.env.SR_TEST_LOCALIZATION === "1") {
            async function setLanguage(page, culture, direction) {
                const picker = page.locator(".language-picker");
                assert.equal(await picker.getByRole("button").count(), 0);
                assert.deepEqual(await picker.locator("option").allTextContents(), ["Türkçe", "English", String.fromCodePoint(1575, 1604, 1593, 1585, 1576, 1610, 1577)]);
                const previous = page.url();
                const theme = await page.locator("html").getAttribute("data-theme");
                await picker.locator("#culture-mode").selectOption(culture);
                await page.waitForFunction(code => document.documentElement.lang === code, culture);
                assert.equal(page.url(), previous);
                assert.equal(await page.locator("html").getAttribute("data-theme"), theme);
                assert.equal(await page.locator("html").getAttribute("lang"), culture);
                assert.equal(await page.locator("html").getAttribute("dir"), direction);
            }
            await visit(anon, "/Account/Login");
            await anon.locator("#Username").fill("sentetik");
            anon.once("dialog", dialog => dialog.dismiss());
            await anon.locator("#culture-mode").selectOption("en-US");
            assert.equal(await anon.locator("#culture-mode").inputValue(), "tr-TR");
            assert.equal(await anon.locator("#Username").inputValue(), "sentetik");
            await visit(anon, "/Account/Login");
            await setLanguage(anon, "en-US", "ltr");
            assert.match(await anon.locator("h1").textContent(), /Sign in/);
            await setLanguage(anon, "ar-EG", "rtl");
            assert.match(await anon.locator("h1").textContent(), /\p{Script=Arabic}/u);
            await photo(anon, "arapca-giris");
            await admin.setViewportSize({ width: 1440, height: 960 });
            await visit(admin, adminPath("dashboard") + "&fromDate=2026-01-01&toDate=2026-12-31");
            await setLanguage(admin, "en-US", "ltr");
            assert.match(await admin.locator("h1").textContent(), /Overview/);
            assert.equal(await admin.locator(".chart-panel h3").first().textContent(), "Monthly accruals and collections");
            await photo(admin, "ingilizce-pano");
            for (const [route, heading] of [
                [process.env.SR_TEST_RECEIPT && "/Receipt/" + process.env.SR_TEST_RECEIPT, /receipt/i],
                [process.env.SR_TEST_PHOTO_REQUEST && "/MaintenancePhotos/" + process.env.SR_TEST_PHOTO_REQUEST, /photos/i]
            ]) {
                if (!route) continue;
                await visit(admin, route);
                assert.match(await admin.locator("h1").textContent(), heading);
            }
            await visit(admin, adminPath("dashboard") + "&fromDate=2026-01-01&toDate=2026-12-31");
            await setLanguage(admin, "ar-EG", "rtl");
            assert.ok(await admin.locator(".sidebar").evaluate(node => node.getBoundingClientRect().right >= innerWidth - 2));
            assert.match(await admin.locator(".chart-panel h3").first().textContent(), /\p{Script=Arabic}/u);
            await admin.locator("#theme-mode").selectOption("dark");
            await photo(admin, "arapca-pano", true);
            for (const route of [
                adminPath("payments") + "&unitId=" + unit, adminPath("reports"), "/Notifications?siteId=" + site,
                process.env.SR_TEST_RECEIPT && "/Receipt/" + process.env.SR_TEST_RECEIPT,
                process.env.SR_TEST_PHOTO_REQUEST && "/MaintenancePhotos/" + process.env.SR_TEST_PHOTO_REQUEST,
                ...["Contracts","Documents","Staff","Users","Settings","Audit"].map(name => "/Admin/" + name + "?siteId=" + site)
            ]) {
                if (!route) continue;
                await visit(admin, route);
                assert.equal(await admin.locator("html").getAttribute("dir"), "rtl");
                assert.match(await admin.locator("h1").textContent(), /\p{Script=Arabic}/u);
            }
            await setLanguage(admin, "tr-TR", "ltr");
            assert.equal(await admin.locator("html").getAttribute("lang"), "tr-TR");
            await setLanguage(admin, "en-US", "ltr");
            await admin.locator(".logout button").click();
            await admin.waitForURL(/\/Account\/Login/);
            assert.match(await admin.locator("h1").textContent(), /Sign in/);
            await admin.reload();
            assert.equal(await admin.locator("html").getAttribute("lang"), "en-US");
            await admin.locator("#Username").fill("ornek-yonetici-01");
            await admin.locator("#Password").fill(process.env.Demo__AdminPassword);
            await admin.locator("form:has(#Username) button[type=submit]").click();
            await admin.waitForURL(/\/Admin\//);
            assert.equal(await admin.locator("html").getAttribute("lang"), "en-US");
            await resident.setViewportSize({ width: 390, height: 900 });
            await visit(resident, "/Resident/Portal");
            await setLanguage(resident, "en-US", "ltr");
            assert.match(await resident.locator("h1").textContent(), /Welcome/);
            await photo(resident, "ingilizce-sakin-mobil");
            await setLanguage(resident, "ar-EG", "rtl");
            assert.match(await resident.locator("h1").textContent(), /\p{Script=Arabic}/u);
            assert.equal(await resident.evaluate(() => document.documentElement.scrollWidth), 390);
            await resident.locator("[data-menu]").click();
            assert.ok(await resident.locator(".sidebar").evaluate(node => node.getBoundingClientRect().right >= innerWidth - 2));
            await resident.keyboard.press("Escape");
            await photo(resident, "arapca-sakin-mobil");
            await setLanguage(resident, "tr-TR", "ltr");
            assert.match(await resident.locator("h1").textContent(), /Hoş geldiniz/);
            await photo(resident, "turkce-sakin-mobil");
            console.log("PASS: Üç dil, kalıcılık, Arapça RTL masaüstü ve mobil, grafik ve ticari ekranlar.");
        }
        console.log("PASS: Sakin bölüm bağlantısı, yerel kaynaklar ve CSP.");
        console.log("Pano ölçümü: " + JSON.stringify(timings[0]));
    } finally {
        await browser.close();
    }
}
run().catch(error => { console.error(error.stack); process.exitCode = 1; });
