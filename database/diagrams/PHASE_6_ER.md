# Phase 6 ilişki uzantısı

Akademik ER içeriği [ER.md](ER.md) dosyasındadır ve akademik temel sürümde korunur. Burada yalnızca ticari tablolar ve mevcut anahtarlara bağları gösterilir. SSMS akademik diyagramı değiştirilmez.

```mermaid
erDiagram
    SITES ||--o{ DOCUMENTS : kapsar
    UNITS o|--o{ DOCUMENTS : iliskilendirir
    USERS ||--o{ DOCUMENTS : yukler
    SITES ||--o{ CONTRACTS : kapsar
    UNIT_RESIDENTS ||--o{ CONTRACTS : baglar
    DOCUMENTS o|--o{ CONTRACTS : eklenir
    MAINTENANCE_REQUESTS ||--o{ MAINTENANCE_ATTACHMENTS : kapsar
    USERS ||--o{ MAINTENANCE_ATTACHMENTS : yukler
    USERS ||--o{ NOTIFICATION_READ_STATES : okur
    SITES ||--o{ NOTIFICATION_READ_STATES : kapsar
```

Documents için SiteId ve UnitId birlikte birim yabancı anahtarını oluşturur. Contracts için site ve birim uyumu yazım prosedüründe doğrulanır. MaintenanceAttachments site kapsamını talep kaydından alır. NotificationReadStates içeriği çoğaltmaz. Tür ve kaynak kimliği okuma fonksiyonunda ilgili Alerts, bakım, sözleşme ve duyuru kaydıyla eşleştirilir. Fiziksel dosyalar SQL dışında konumlandırılır.

Mevcut Staff tablosu uzmanlık alanı, Users oturum sürümü, Settings yükleme sınırı ve bakım tercihi kazanır. Ödeme makbuzu mevcut Payments ve PaymentAllocations kayıtlarından okunur. AuditLogs ve duyuru tabloları mevcut ilişkileriyle kullanılır.
