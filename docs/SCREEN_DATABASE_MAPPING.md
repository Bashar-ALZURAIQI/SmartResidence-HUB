# Akademik ekran–veritabanı eşlemesi

Uygulama durumunun kanıtı SQL ve HTTP testleriyle ayrı ayrı kaydedilir. Razor Pages URL'leri aşağıdaki gibidir.

| Ekran | Yol ve rol | Tablo ve SQL arayüzü | İlgili kurallar | HTTP doğrulaması ve durum |
|---|---|---|---|---|
| Giriş | /Account/Login, iki rol | Users, UserRoles, Roles, Sites; usp_WebLogin ve usp_WebIdentity | Rol ve oturum | HTTP iki rolü, hatalı parolayı, CSRF ve çıkışı doğruladı. Tested. |
| Tanımlar | /Admin/Workspace/sites, /blocks, /units, /unit-types, /tariffs, /expense-types; yönetici | Sites, Blocks, Units, UnitTypes, DuesTariffs, ExpenseTypes; usp_WebAdminRead ve usp_WebSaveDefinition | K3 için tür ve tarife | HTTP altı tanım sayfasını ve blok ekleme/düzenleme/silmeyi doğruladı. Tested. |
| Sakin ve Bağımsız Bölüm | /Admin/Workspace/residents; yönetici | Residents, UnitResidents, Units; usp_WebSaveResident, usp_WebEditRelation, usp_AssignResidentToUnit | K8 için ilişki kapsamı | HTTP listeyi ve sakin/ikamet transaction sonucunu doğruladı. Tested. |
| Aidat ve Gider | /Admin/Workspace/dues ve /expenses; yönetici | DuesAccruals, DuesTariffs, Accounts, Expenses; usp_WebGenerateDues, usp_GenerateMonthlyDues, usp_RecordExpense | K3, K7 yenilemesi | HTTP tahakkuk ve gider yazımlarını doğruladı. Tested. |
| Ödeme ve Borç | /Admin/Workspace/payments ve /Resident/Portal | Payments, PaymentAllocations, DuesAccruals; usp_RecordPaymentAndAllocate, usp_WebResidentRead, fn_CalculateLateFee, fn_GetAccrualBalances, fn_GetUnitOutstandingDebt | K4–K7 | HTTP geçersiz ve geçerli ödeme ile SQL dağıtım toplamını doğruladı. Tested. |
| Arıza ve Hizmet | /Admin/Workspace/maintenance ve /Resident/Portal | MaintenanceRequests, MaintenanceCategories, Staff, MaintenanceStatusHistory; usp_UpdateMaintenanceRequest, usp_CreateMaintenanceRequest, trg_MaintenanceStatusHistory | K8 | HTTP talep oluşturma, başka kayıt reddi ve trigger geçmişini doğruladı. Tested. |
| Raporlar | /Admin/Workspace/reports; yönetici | usp_GetSiteReport; vw_UnitDebtSummary, vw_MonthlyAccrualAndCollection, vw_ExpenseCategorySummary, vw_OpenAndOverdueMaintenance | K6, borç ve tahsilat | HTTP dört raporu ve gider tarih filtresini doğruladı; kaynak toplamları SQL paketinde karşılaştırıldı. Tested. |

Test edilen işlev ve veri güvenliği senaryoları [Phase 4 doğrulama kaydında](PHASE_4_VERIFICATION.md). Borç raporu güncel iş tarihini; aylık rapor, gider ve bakım raporları türlerine uygun tarih filtrelerini kullanır.

Phase 5 akademik yolları korur. Yönetici panosu usp_WebDashboardAnalytics, site duyuruları usp_WebAdminRead kullanır. Ödeme özetleri ve tablo sayıları aynı SQL okuma sözleşmesine eklenmiştir. Bakım zaman çizelgesi mevcut trigger tarihçesini, sakin bölümleri mevcut yetki kapsamını gösterir.
