using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class UsersModel(SqlGateway database, PasswordHasher<string> hasher) : PageModel
{
    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int? Id { get; set; }
    [BindProperty] public string Username { get; set; } = "";
    [BindProperty] public int ResidentId { get; set; }
    [BindProperty] public bool Active { get; set; } = true;
    [BindProperty] public string? NewPassword { get; set; }
    [BindProperty] public string? RepeatPassword { get; set; }
    [TempData] public string? Notice { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult Accounts { get; private set; } = SqlResult.Empty;
    public SqlResult Residents { get; private set; } = SqlResult.Empty;
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (!ModelState.IsValid || Id is <= 0) return BadRequest();
        try { return await LoadAsync(true, token); }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        if (SiteId < 1 || Id is <= 0) return BadRequest();
        Username = Username?.Trim() ?? "";
        if (Username.Length is < 3 or > 100 || Username.Any(c => char.IsWhiteSpace(c) || char.IsControl(c)) || ResidentId <= 0)
            ModelState.AddModelError("", "Kullanıcı adı ve sakin seçimi geçersiz.");
        if ((Id is null || !string.IsNullOrEmpty(NewPassword) || !string.IsNullOrEmpty(RepeatPassword))
            && (NewPassword is null || !AccountService.ValidNewPassword(NewPassword) || NewPassword != RepeatPassword))
            ModelState.AddModelError("", "14–128 karakterlik eşleşen parolalar girin.");

        try
        {
            if (!ModelState.IsValid) return await LoadAsync(false, token);
            var hash = string.IsNullOrEmpty(NewPassword) ? null : hasher.HashPassword(Username, NewPassword);
            var data = await database.CallAsync("dbo.usp_WebSaveResidentAccount", token,
                Param("@ActorUserId", Actor), Param("@SiteId", SiteId), Param("@Id", Id), Param("@Username", Username),
                Param("@ResidentId", ResidentId), Param("@Active", Active), Param("@Hash", hash));
            Notice = "Sakin hesabı kaydedildi.";
            return RedirectToPage(new { siteId = SiteId, id = data[0].Rows[0][0] });
        }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
        catch (SqlException ex) when (ex.Number is 53043 or 2601 or 2627)
        {
            ModelState.AddModelError("", "Kullanıcı adı kullanımda.");
            return await LoadAsync(false, token);
        }
    }

    private async Task<IActionResult> LoadAsync(bool populate, CancellationToken token)
    {
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } site) SiteId = (int)site[0]!;
        if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
        var results = await database.CallAsync("dbo.usp_WebResidentAccounts", token, Param("@ActorUserId", Actor), Param("@SiteId", SiteId));
        Accounts = results[0];
        Residents = results[1];
        if (Id is int id)
        {
            if (Accounts.Rows.FirstOrDefault(row => (int)row[0]! == id) is not { } entry) return NotFound();
            if (populate)
            {
                Username = (string)entry[1]!;
                ResidentId = (int)entry[2]!;
                Active = (bool)entry[4]!;
            }
        }
        Response.Headers.CacheControl = "no-store";
        return Page();
    }
}
