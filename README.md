# SmartResidence HUB

Phase 9 yerel akademik teslim adayının [doğrulama kaydı](docs/PHASE_9_VERIFICATION.md) ve [ilerleme belgesi](docs/PHASE_9_PROGRESS.md) hazır. Özel teslim dosyaları yerel kalır.

Bağımsız bölüm, sakin, aidat, ödeme, gider ve arıza yönetimi için yerel web uygulaması. Akademik konu **D — Apartman / Site Aidat, Gider ve Arıza Takip Sistemi**.

| Belge | İçerik |
|---|---|
| [ENVIRONMENT](docs/ENVIRONMENT.md) | Araçlar ve SQL Server bağlantısı |
| [ACADEMIC_REQUIREMENTS](docs/ACADEMIC_REQUIREMENTS.md) | Resmî koşullar ve teslim |
| [REQUIREMENTS](docs/REQUIREMENTS.md) | Ekranlar ve raporlar |
| [PROJECT_RULES](docs/PROJECT_RULES.md) | K3–K8 ve varsayımlar |
| [PRODUCT_SPEC](docs/PRODUCT_SPEC.md) | Arayüz ve ürün kapsamı |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | Mimari ve dosya düzeni |
| [DATABASE_DESIGN](docs/DATABASE_DESIGN.md) | Şema ve SQL nesneleri |
| [DEVELOPMENT_PLAN](docs/DEVELOPMENT_PLAN.md) | Aşamalar ve kabul ölçütleri |
| [TESTING_PLAN](docs/TESTING_PLAN.md) | Test planı |
| [COMPLIANCE_MATRIX](docs/COMPLIANCE_MATRIX.md) | Akademik puan ve kanıt matrisi |
| [USER_GUIDE](docs/USER_GUIDE.md) | Kurulum ve kullanım taslağı |
| [PRESENTATION_GUIDE](docs/PRESENTATION_GUIDE.md) | Sunum ve rapor taslağı |
| [DATA_DICTIONARY](docs/DATA_DICTIONARY.md) | Sütunlar ve kısıtlar |
| [SEED_PLAN](docs/SEED_PLAN.md) | Sentetik veri planı |
| [PHASE_2_VERIFICATION](docs/PHASE_2_VERIFICATION.md) | Gerçek şema testi ve SSMS kaydı |

Phase 2 şeması yerel SQL Server'da kurulup sınandı. [Kurulum ve doğrulama](database/README.md). Phase 3 SQL iş kuralları aşağıda belgelenmiştir.

## GitHub yayını

PUBLIC hedef kullanıcı tarafından seçildi. İçerik ve commit yazar üstverisi denetlenir. Kişisel bilgiler, ödev PDF'si ve yerel teslim dosyaları yayımlanmaz. Akademik teslim yalnızca DBS üzerinden yapılır.

## Phase 3 veritabanı

K3–K8, 8 prosedür, 5 trigger, 6 fonksiyon ve 4 rapor view'ı yerel SQL Server'da uygulandı. Phase 4 web ekranları bu SQL çekirdeğini kullanır. Onaylanan e-posta üstverisi yerel yedek ve içerik denetiminden sonra düzeltildi. Ana dal GitHub ile eşleştirildi.

- [SQL nesne kataloğu](docs/SQL_OBJECT_CATALOG.md)
- [Finansal davranış](docs/FINANCIAL_RULES.md)
- [Sentetik veri raporu](docs/SEED_DATA_REPORT.md)
- [Phase 3 doğrulama kaydı](docs/PHASE_3_VERIFICATION.md)

## Yerel web uygulaması

Windows'ta depo kökünde START.cmd dosyasına çift tıklayın. Mevcut SmartResidenceDB ve .NET 10 SDK kullanılır. CMD komutları Windows PowerShell 5.1 ile çalışır.

| Komut | İşlev |
|---|---|
| START.cmd | SQL geçişi, sağlık denetimi ve tarayıcı açılışı |
| ACCOUNTS.cmd | Yalnız bu Windows kullanıcısına ait yerel gösterim bilgileri |
| STATUS.cmd | Süreç ve SQL bağlantısı |
| STOP.cmd | Uygulama sürecinin düzenli kapanışı |

Yerel adres http://127.0.0.1:5094.

[Windows kurulumu ve ayrı sentetik SQL ortamı](docs/INSTALLATION_GUIDE.md)

- [Kullanıcı kılavuzu](docs/USER_GUIDE.md)
- [Web mimarisi](docs/WEB_ARCHITECTURE.md)
- [Yetki modeli](docs/AUTHORIZATION_MODEL.md)
- [Tasarım sistemi](docs/DESIGN_SYSTEM.md)
- [Akademik ekran–SQL eşlemesi](docs/SCREEN_DATABASE_MAPPING.md)
- [Doğrulama](docs/PHASE_4_VERIFICATION.md)
- [İlerleme kaydı](docs/PHASE_4_PROGRESS.md)

## Phase 5

- [İlerleme kaydı](docs/PHASE_5_PROGRESS.md)
- [Doğrulama](docs/PHASE_5_VERIFICATION.md)
- [Pano ölçüleri](docs/DASHBOARD_METRICS.md)
- [Arayüz bileşenleri](docs/UI_COMPONENTS.md)
- [Erişilebilirlik incelemesi](docs/ACCESSIBILITY_REVIEW.md)

## Phase 6

- [İlerleme ve son kontrol noktası](docs/PHASE_6_PROGRESS.md)
- [Doğrulama sonuçları](docs/PHASE_6_VERIFICATION.md)
- [Ticari özellikler](docs/COMMERCIAL_FEATURES.md)
- [Rapor dışa aktarma](docs/REPORT_EXPORTS.md)
- [Belge ve fotoğraf güvenliği](docs/DOCUMENT_STORAGE.md)
- [Yerelleştirme](docs/LOCALIZATION.md)
- [Yerel yedek ve geri yükleme](docs/BACKUP_AND_RECOVERY.md)
- [Ticari ER uzantısı](database/diagrams/PHASE_6_ER.md)
- [Performans](docs/PERFORMANCE.md)
- [Üretime geçiş gereksinimleri](docs/PRODUCTION_READINESS.md)

v0.5.0-academic-baseline etiketi akademik temel için yerel geri dönüş noktasıdır. Uygulama yerel geliştirme ortamında çalışır.

## Phase 7

- [İlerleme ve kontrol noktası](docs/PHASE_7_PROGRESS.md)
- [Doğrulama sonuçları](docs/PHASE_7_VERIFICATION.md)
- [Windows kurulumu](docs/INSTALLATION_GUIDE.md)
- [Dil seçimi ve çeviri kapsamı](docs/LOCALIZATION.md)
- [Yerel güvenlik denetimi](docs/SECURITY_REVIEW.md)
- [SQL Server sürüm kapsamı](docs/SQL_SERVER_COMPATIBILITY.md)
- [Bağımlılık ve lisanslar](docs/DEPENDENCY_REVIEW.md)
- [Eşzamanlı HTTP yükü](docs/LOAD_TEST_RESULTS.md)
- [Yerel sürüm değerlendirmesi](docs/RELEASE_READINESS.md)
