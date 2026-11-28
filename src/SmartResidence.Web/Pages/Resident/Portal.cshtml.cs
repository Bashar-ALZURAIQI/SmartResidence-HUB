using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Pages.Admin;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages.Resident;

public sealed class PortalModel(SqlGateway database) : PageModel
{
    [BindProperty(SupportsGet = true)] public int? UnitId { get; set; }
    [BindProperty(SupportsGet = true)] public int? RequestId { get; set; }
    [BindProperty, Range(1, int.MaxValue, ErrorMessage = "Kategori seçin.")]
    public int CategoryId { get; set; }

    [BindProperty, Required(ErrorMessage = "Açıklama gerekli."), StringLength(2000, ErrorMessage = "Açıklama en çok 2000 karakter olabilir.")]
    public string Description { get; set; } = "";

    [BindProperty, Required(ErrorMessage = "Hedef tarih gerekli.")]
    public DateOnly? TargetDate { get; set; }
    [TempData] public string? Notice { get; set; }
    public List<SqlResult> Tables { get; private set; } = [];

    public async Task<IActionResult> OnGetAsync(CancellationToken token)
    {
        if (ModelState.Any(entry => entry.Value?.Errors.Count > 0 && entry.Key is (nameof(UnitId) or nameof(RequestId))))
            return BadRequest(UiText.Message(HttpContext, "Bağımsız bölüm veya talep bilgisi geçersiz."));
        ModelState.Remove(nameof(CategoryId));
        ModelState.Remove(nameof(Description));
        ModelState.Remove(nameof(TargetDate));
        try
        {
            await ReadAsync(token);
            return Page();
        }
        catch (SqlException error) when (error.Number == 52021)
        {
            return Forbid();
        }
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken token)
    {
        try
        {
            if (ModelState.IsValid && UnitId is > 0)
            {
                await database.CallAsync("dbo.usp_CreateMaintenanceRequest", token,
                    Param("@ActorUserId", AccountService.Actor(User)), Param("@UnitId", UnitId),
                    Param("@CategoryId", CategoryId), Param("@Description", Description.Trim()), Param("@TargetDate", TargetDate));
                Notice = "Arıza veya hizmet talebiniz kaydedildi.";
                return RedirectToPage(new { unitId = UnitId });
            }

            if (UnitId is null) ModelState.AddModelError("", "Bağımsız bölüm seçin.");
            await ReadAsync(token);
            return Page();
        }
        catch (SqlException error) when (error.Number == 52021)
        {
            return Forbid();
        }
        catch (SqlException error)
        {
            ModelState.AddModelError("", WorkspaceModel.UserMessage(error));
            await ReadAsync(token);
            return Page();
        }
    }

    private async Task ReadAsync(CancellationToken token)
    {
        Tables = await database.CallAsync("dbo.usp_WebResidentRead", token,
            Param("@ActorUserId", AccountService.Actor(User)), Param("@UnitId", UnitId), Param("@RequestId", RequestId));
        if (UnitId is null && Tables[0].Rows.FirstOrDefault() is { } unit) UnitId = (int)unit[0]!;
    }
}
