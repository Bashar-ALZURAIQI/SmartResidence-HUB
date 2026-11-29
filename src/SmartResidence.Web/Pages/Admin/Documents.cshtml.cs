using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

[RequestSizeLimit(ProtectedDocuments.MaxBytes + 65536)]
public sealed class DocumentsModel(SqlGateway database, ProtectedDocuments files) : PageModel
{
    public static IReadOnlyDictionary<string, string> Types { get; } = new Dictionary<string, string>
    {
        ["Contract"] = "Sözleşme", ["Invoice"] = "Fatura", ["Expense"] = "Gider belgesi",
        ["Management"] = "Yönetim belgesi", ["Maintenance"] = "Bakım belgesi", ["Unit"] = "Bölüm belgesi"
    };

    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int PageNo { get; set; } = 1;
    [BindProperty] public int? UnitId { get; set; }
    [BindProperty] public string Type { get; set; } = "Management";
    [BindProperty] public IFormFile? FileUpload { get; set; }
    [TempData] public string? Notice { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult Units { get; private set; } = SqlResult.Empty;
    public SqlResult Documents { get; private set; } = SqlResult.Empty;
    public int LimitMb { get; private set; } = 10;
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(int? id, CancellationToken token)
    {
        if (!ModelState.IsValid || PageNo is < 1 or > 100_000 || id is <= 0) return BadRequest();
        try
        {
            if (id is null) return await LoadPageAsync(token);
            var results = await ReadAsync(id, token);
            var entry = results[0].Rows.FirstOrDefault();
            if (entry is null) return NotFound();
            var bytes = await files.ReadAsync((Guid)entry[0]!, (int)entry[1]!, (string)entry[2]!, token);
            if (bytes is null) return NotFound();
            Response.Headers.CacheControl = "no-store";
            return File(bytes, "application/pdf", (string)entry[3]!);
        }
        catch (SqlException error) when (error.Number == 52001)
        {
            return id is null ? Forbid() : NotFound();
        }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || SiteId < 1 || UnitId is <= 0 || !Types.ContainsKey(Type) || FileUpload is null)
            return BadRequest(UiText.Message(HttpContext, "Belge bilgileri geçersiz."));
        var name = Path.GetFileName(FileUpload.FileName);
        if (name.Length is < 5 or > 160 || name.Any(char.IsControl) || name != FileUpload.FileName)
            return BadRequest(UiText.Message(HttpContext, "Geçersiz dosya adı."));

        StoredDocument? stored = null;
        try
        {
            // Dosya yazmadan önce SQL kapsamı doğrulanır. Kayıt sırasında ikinci kez denetlenir.
            var scope = await ReadAsync(null, token);
            LimitMb = (int)scope[1].Rows[0][0]!;
            if (FileUpload.Length > LimitMb * 1048576L)
                throw new FormatException(UiText.Message(HttpContext, "Sitenin yükleme sınırı {0} MB.", LimitMb));
            stored = await files.SavePdfAsync(FileUpload, token);
            await database.CallAsync("dbo.usp_WebWriteDocument", token,
                Param("@ActorUserId", Actor), Param("@SiteId", SiteId), Param("@Action", "Upload"),
                Param("@UnitId", UnitId), Param("@Type", Type), Param("@OriginalName", name),
                Param("@StorageKey", stored.Key), Param("@Length", stored.Length), Param("@Hash", stored.Hash));
            Notice = "Belge yüklendi.";
            return RedirectToPage(new { siteId = SiteId });
        }
        catch (FormatException error)
        {
            ModelState.AddModelError("", error.Message);
            return await LoadPageAsync(token);
        }
        catch (SqlException error) when (error.Number == 52001)
        {
            if (stored is not null) files.DeleteUnregistered(stored.Key);
            return Forbid();
        }
        catch (SqlException error) when (error.Number == 53047)
        {
            if (stored is not null) files.DeleteUnregistered(stored.Key);
            ModelState.AddModelError("", "Sitenin belge yükleme sınırı aşıldı.");
            return await LoadPageAsync(token);
        }
    }

    public async Task<IActionResult> OnPostArchiveAsync(int id, CancellationToken token)
    {
        if (!ModelState.IsValid || SiteId < 1 || id < 1) return BadRequest();
        try
        {
            await database.CallAsync("dbo.usp_WebWriteDocument", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId),
                Param("@DocumentId", id), Param("@Action", "Archive"));
            Notice = "Belge arşivlendi.";
            return RedirectToPage(new { siteId = SiteId });
        }
        catch (SqlException error) when (error.Number == 52001)
        {
            return NotFound();
        }
    }

    private async Task<IActionResult> LoadPageAsync(CancellationToken token)
    {
        Response.Headers.CacheControl = "no-store";
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } available)
            SiteId = (int)available[0]!;
        if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
        var options = await database.CallAsync("dbo.usp_WebAdminOptions", token,
            Param("@ActorUserId", Actor), Param("@SiteId", SiteId));
        Units = options[1];
        var list = await ReadAsync(null, token);
        Documents = list[0];
        LimitMb = (int)list[1].Rows[0][0]!;
        return Page();
    }

    private Task<List<SqlResult>> ReadAsync(int? id, CancellationToken token) =>
        database.CallAsync("dbo.usp_WebDocuments", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId),
            Param("@DocumentId", id), Param("@Page", PageNo));
}
