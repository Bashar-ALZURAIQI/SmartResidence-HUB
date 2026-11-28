using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using SmartResidence.Web.Data;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages;

[RequestSizeLimit(ProtectedDocuments.MaxBytes + 65536)]
public sealed class MaintenancePhotosModel(SqlGateway database, ProtectedDocuments files) : PageModel
{
    [BindProperty] public IFormFile? ImageUpload { get; set; }
    [TempData] public string? Notice { get; set; }
    public SqlResult Photos { get; private set; } = SqlResult.Empty;
    public int RequestId { get; private set; }
    private int Actor => AccountService.Actor(User);

    public async Task<IActionResult> OnGetAsync(int id, int? photo, bool download, CancellationToken token)
    {
        if (!ModelState.IsValid || id < 1 || photo is <= 0) return NotFound();
        try
        {
            var data = await ReadAsync(id, photo, token);
            Response.Headers.CacheControl = "no-store";
            if (photo is null)
            {
                RequestId = id;
                Photos = data;
                return Page();
            }
            if (data.Rows.FirstOrDefault() is not { } row) return NotFound();
            var bytes = await files.ReadPhotoAsync((Guid)row[0]!, (int)row[1]!, (string)row[2]!, token);
            if (bytes is null) return NotFound();
            return download ? File(bytes, "image/png", $"talep-{id}-fotograf-{photo}.png") : File(bytes, "image/png");
        }
        catch (SqlException ex) when (ex.Number == 52021) { return NotFound(); }
    }

    public async Task<IActionResult> OnPostAsync(int id, CancellationToken token)
    {
        if (!ModelState.IsValid || id < 1 || ImageUpload is null) return BadRequest("Fotoğraf seçilmelidir.");
        StoredDocument? stored = null;
        try
        {
            await ReadAsync(id, null, token);
            stored = await files.SavePhotoAsync(ImageUpload, token);
            await database.CallAsync("dbo.usp_WebAddMaintenancePhoto", token,
                Param("@ActorUserId", Actor), Param("@RequestId", id), Param("@StorageKey", stored.Key),
                Param("@Length", stored.Length), Param("@Hash", stored.Hash));
            Notice = "Fotoğraf eklendi.";
            return RedirectToPage(new { id });
        }
        catch (SqlException ex) when (ex.Number is 52021 or 53042)
        {
            if (stored is not null) files.DeleteUnregisteredPhoto(stored.Key);
            if (ex.Number == 52021) return NotFound();
            Notice = "Bir talebe en fazla 12 fotoğraf eklenebilir.";
            return RedirectToPage(new { id });
        }
        catch (FormatException ex)
        {
            Notice = ex.Message;
            return RedirectToPage(new { id });
        }
    }

    private async Task<SqlResult> ReadAsync(int id, int? photo, CancellationToken token) =>
        (await database.CallAsync("dbo.usp_WebMaintenancePhotos", token, Param("@ActorUserId", Actor),
            Param("@RequestId", id), Param("@AttachmentId", photo)))[0];
}
