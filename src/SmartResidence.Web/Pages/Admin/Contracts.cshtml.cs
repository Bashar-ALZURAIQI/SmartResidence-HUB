using System.Globalization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class ContractsModel(SqlGateway database) : PageModel
{
    public static IReadOnlyDictionary<string, string> Types { get; } = new Dictionary<string, string>
        { ["Lease"] = "Kira", ["Occupancy"] = "Kullanım", ["Other"] = "Diğer" };

    public static IReadOnlyDictionary<string, string> Statuses { get; } = new Dictionary<string, string>
        { ["Draft"] = "Taslak", ["Active"] = "Etkin", ["Ended"] = "Sona erdi", ["Cancelled"] = "İptal" };

    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int? Id { get; set; }
    [BindProperty] public int RelationId { get; set; }
    [BindProperty] public int? DocumentId { get; set; }
    [BindProperty] public string Type { get; set; } = "Lease";
    [BindProperty] public DateOnly? Start { get; set; }
    [BindProperty] public DateOnly? End { get; set; }
    [BindProperty] public string Status { get; set; } = "Draft";
    [BindProperty] public string? Notes { get; set; }
    [BindProperty] public string? Revision { get; set; }
    [TempData] public string? Notice { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult Contracts { get; private set; } = SqlResult.Empty;
    public SqlResult Relations { get; private set; } = SqlResult.Empty;
    public SqlResult Documents { get; private set; } = SqlResult.Empty;
    public SqlResult History { get; private set; } = SqlResult.Empty;
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || Id is <= 0) return BadRequest();
        try { return await LoadPageAsync(true, token); }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (SiteId < 1 || Id is <= 0) return BadRequest();
        if (!ModelState.IsValid || RelationId < 1 || !Types.ContainsKey(Type) || !Statuses.ContainsKey(Status)
            || Start is null || End is null || Start > End || Notes?.Length > 1000)
            ModelState.AddModelError("", "Sözleşme bilgilerini ve tarih aralığını denetleyin.");
        try
        {
            if (!ModelState.IsValid) return await LoadPageAsync(false, token);
            var saved = await database.CallAsync("dbo.usp_WebWriteContract", token,
                Param("@ActorUserId", Actor), Param("@SiteId", SiteId), Param("@Id", Id), Param("@UnitResidentId", RelationId),
                Param("@DocumentId", DocumentId), Param("@Type", Type), Param("@Start", Start), Param("@End", End),
                Param("@Status", Status), Param("@Notes", Notes), Param("@Revision", Revision));
            Notice = "Sözleşme kaydedildi.";
            return RedirectToPage(new { siteId = SiteId, id = saved[0].Rows[0][0] });
        }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
        catch (SqlException ex) when (ex.Number == 53041)
        {
            return StatusCode(StatusCodes.Status409Conflict, "Sözleşme değişti. Düzenleme sayfasını yeniden açın.");
        }
    }

    public static string DateField(DateOnly? value) => value?.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) ?? "";

    private async Task<IActionResult> LoadPageAsync(bool populate, CancellationToken token)
    {
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } site) SiteId = (int)site[0]!;
        if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
        var values = await database.CallAsync("dbo.usp_WebContracts", token, Param("@ActorUserId", Actor),
            Param("@SiteId", SiteId), Param("@Id", Id));
        Contracts = values[0];
        Relations = values[1];
        Documents = values[2];
        History = values[4];
        if (Id is not null)
        {
            if (values[3].Rows.FirstOrDefault() is not { } entry) return NotFound();
            if (populate)
            {
                RelationId = (int)entry[0]!;
                DocumentId = (int?)entry[1];
                Type = (string)entry[2]!;
                Start = DateOnly.FromDateTime((DateTime)entry[3]!);
                End = DateOnly.FromDateTime((DateTime)entry[4]!);
                Status = (string)entry[5]!;
                Notes = (string?)entry[6];
                Revision = (string)entry[7]!;
            }
        }
        Response.Headers.CacheControl = "no-store";
        return Page();
    }
}
