using System.Globalization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class SettingsModel(SqlGateway database) : PageModel
{
    private static readonly CultureInfo Turkish = CultureInfo.GetCultureInfo("tr-TR");
    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty] public string SiteName { get; set; } = "";
    [BindProperty] public string DailyFee { get; set; } = "";
    [BindProperty] public int UploadMb { get; set; } = 10;
    [BindProperty] public bool MaintenanceNotices { get; set; } = true;
    [TempData] public string? Notice { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public int Threshold { get; private set; }
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ModelState.IsValid) return BadRequest();
        try { return await LoadAsync(true, token); }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (SiteId < 1) return BadRequest();
        SiteName = SiteName?.Trim() ?? "";
        var parsed = decimal.TryParse(DailyFee?.Trim(), NumberStyles.AllowDecimalPoint, Turkish, out var fee);
        if (!parsed || fee != decimal.Round(fee, 2) || fee > 99_999_999_999_999_999.99m
            || SiteName.Length is < 1 or > 160 || UploadMb is < 1 or > 10)
            ModelState.AddModelError("", "Site adını, 1–10 MB sınırını ve kuruş hassasiyetindeki günlük bedeli denetleyin.");
        try
        {
            if (!ModelState.IsValid) return await LoadAsync(false, token);
            await database.CallAsync("dbo.usp_WebSaveSiteSettings", token, Param("@ActorUserId", Actor),
                Param("@SiteId", SiteId), Param("@Name", SiteName), Param("@DailyFee", fee),
                Param("@UploadMb", UploadMb), Param("@MaintenanceNotices", MaintenanceNotices));
            Notice = "Site ayarları kaydedildi.";
            return RedirectToPage(new { siteId = SiteId });
        }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
        catch (SqlException ex) when (ex.Number == 52030)
        {
            ModelState.AddModelError("", "Finans işlemi sürüyor. Ayarları yeniden gönderin.");
            return await LoadAsync(false, token);
        }
    }

    private async Task<IActionResult> LoadAsync(bool populate, CancellationToken token)
    {
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } site) SiteId = (int)site[0]!;
        if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
        var data = (await database.CallAsync("dbo.usp_WebSiteSettings", token,
            Param("@ActorUserId", Actor), Param("@SiteId", SiteId)))[0];
        if (data.Rows.FirstOrDefault() is not { } row) return NotFound();
        Threshold = (int)row[2]!;
        if (populate)
        {
            SiteName = (string)row[0]!;
            DailyFee = ((decimal)row[1]!).ToString("F2", Turkish);
            UploadMb = (int)row[3]!;
            MaintenanceNotices = (bool)row[4]!;
        }
        return Page();
    }
}
