using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Admin;

public sealed class StaffModel(SqlGateway database) : PageModel
{
    [BindProperty(SupportsGet = true)] public int SiteId { get; set; }
    [BindProperty(SupportsGet = true)] public int? Id { get; set; }
    [BindProperty] public string FullName { get; set; } = "";
    [BindProperty] public string? Specialization { get; set; }
    [BindProperty] public bool Active { get; set; } = true;
    [TempData] public string? Notice { get; set; }
    public SqlResult Sites { get; private set; } = SqlResult.Empty;
    public SqlResult People { get; private set; } = SqlResult.Empty;
    public SqlResult Tasks { get; private set; } = SqlResult.Empty;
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
        FullName = FullName?.Trim() ?? "";
        if (FullName.Length is < 1 or > 160 || Specialization?.Length > 120)
            ModelState.AddModelError("", "Personel adı ile uzmanlık alanını denetleyin.");
        try
        {
            if (!ModelState.IsValid) return await LoadAsync(false, token);
            var saved = await database.CallAsync("dbo.usp_WebSaveStaff", token, Param("@ActorUserId", Actor),
                Param("@SiteId", SiteId), Param("@StaffId", Id), Param("@Name", FullName),
                Param("@Specialization", Specialization?.Trim()), Param("@Active", Active));
            Notice = "Personel kaydedildi.";
            return RedirectToPage(new { siteId = SiteId, id = saved[0].Rows[0][0] });
        }
        catch (SqlException ex) when (ex.Number == 52001) { return Forbid(); }
    }

    private async Task<IActionResult> LoadAsync(bool populate, CancellationToken token)
    {
        Sites = (await database.CallAsync("dbo.usp_WebAdminSites", token, Param("@ActorUserId", Actor)))[0];
        if (SiteId == 0 && Sites.Rows.FirstOrDefault(row => row[2] is true) is { } site) SiteId = (int)site[0]!;
        if (!Sites.Rows.Any(row => (int)row[0]! == SiteId && row[2] is true)) return Forbid();
        var values = await database.CallAsync("dbo.usp_WebStaff", token, Param("@ActorUserId", Actor),
            Param("@SiteId", SiteId), Param("@StaffId", Id));
        People = values[0];
        Tasks = values[1];
        if (Id is int id)
        {
            if (People.Rows.FirstOrDefault(row => (int)row[0]! == id) is not { } row) return NotFound();
            if (populate)
            {
                FullName = (string)row[1]!;
                Specialization = (string?)row[2];
                Active = (bool)row[3]!;
            }
        }
        Response.Headers.CacheControl = "no-store";
        return Page();
    }
}
