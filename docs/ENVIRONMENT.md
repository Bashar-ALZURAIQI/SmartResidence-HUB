# Çalışma ortamı

28 Kasım 2026, İstanbul saati.

| Araç | Phase 0 gözlemi |
|---|---|
| Windows | 26H2, 26300.9974 |
| .NET SDK | 10.0.403, 10.0.401, 9.0.309 |
| ASP.NET Core | 10.0.14 çalışma zamanı. Hedef net10.0 LTS. [Microsoft destek ilkesi](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core) |
| SQL Server | Windows Authentication ile .\SQLEXPRESS, 17.0.1155.3 Express Edition (64-bit) |
| SSMS | 22.11.12328.437; Database Diagrams doğrulaması Phase 2 kapsamındadır |
| sqlcmd | ODBC Driver 18 ile mevcut |
| Git | 2.53.0.windows.3; Phase 0 başında commit ve remote yoktu |
| Visual Studio | Community mevcut; CLI yerine kullanılırsa ASP.NET iş yükü kontrol edilir |

Yalıtılmış oturumda örnek keşfi ve Shared Memory bağlantısı başarısız oldu. Yalıtım dışında salt okunur bağlantı başarılı oldu. Yerel tanılama için kullanılan `-C`, sertifikaya güven seçeneğidir. Sistem ayarı veya veri değiştirilmedi. PDF'nin 14 sayfası metin olarak okundu, görselleştirmede Symbol yazı tipi bildirimi alındı.

Phase 4 için Microsoft.Data.SqlClient, Bootstrap 5 ve Chart.js yerel olarak hazırlanır. Phase 8 öncesinde Word ve temiz gösterim ortamı kontrol edilir.

Phase 2'de aynı örnek ve sürüm yeniden doğrulandı. SSMS 22'de Database Diagrams kullanıldı. [Sonuçlar](PHASE_2_VERIFICATION.md).
