using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class AuditModel(SqlGateway database) : PageModel
{
    public static IReadOnlyDictionary<string, string> Types { get; } = new Dictionary<string, string>
    {
        ["Payment"]="Ödeme", ["DuesAccrual"]="Tahakkuk", ["Expense"]="Gider", ["Contract"]="Sözleşme",
        ["Document"]="Belge", ["MaintenancePhoto"]="Arıza fotoğrafı", ["Staff"]="Personel",
        ["User"]="Hesap", ["SiteSettings"]="Site ayarı", ["Administrator"]="Yönetici hesabı"
    };
    public static IReadOnlyDictionary<string, string> Actions { get; } = new Dictionary<string, string>
    {
        ["Insert"]="Oluşturma", ["Create"]="Oluşturma", ["Update"]="Güncelleme", ["Upload"]="Yükleme",
        ["Archive"]="Arşivleme", ["DownloadRequested"]="İndirme isteği",
        ["PasswordReset"]="Parola sıfırlama", ["PasswordChange"]="Parola değiştirme",
        ["SiteGrant"]="Site yetkisi ekleme", ["SiteRevoke"]="Site yetkisi kaldırma",
        ["Activate"]="Hesabı etkinleştirme", ["Deactivate"]="Hesabı pasife alma"
    };

    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int PageNo { get; set; } = 1;
    [BindProperty(SupportsGet = true)] public string? Entity { get; set; }
    [BindProperty(SupportsGet = true)] public string? Search { get; set; }
    [BindProperty(SupportsGet = true)] public DateOnly? From { get; set; }
    [BindProperty(SupportsGet = true)] public DateOnly? To { get; set; }
    [BindProperty(SupportsGet = true)] public string Sort { get; set; } = "Newest";
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult Entries { get; private set; } = SqlResult.Empty;
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || PageNo is < 1 or > 100_000 || From > To || Search?.Length > 100
            || Entity is not null && !Types.ContainsKey(Entity) || Sort is not ("Newest" or "Oldest"))
            return BadRequest(UiText.Message(HttpContext, "Denetim filtresi geçersiz."));
        try
        {
            Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
            if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } site) SiteId = (int)site[0]!;
            if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
            Entries = (await database.CallAsync("dbo.usp_WebAuditLog", token, Param("@ActorUserId", Actor),
                Param("@SiteId", SiteId), Param("@Entity", Entity), Param("@Search", Search?.Trim()),
                Param("@From", From), Param("@To", To), Param("@Page", PageNo), Param("@Sort", Sort)))[0];
            Response.Headers.CacheControl = "no-store";
            return Page();
        }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }
}
