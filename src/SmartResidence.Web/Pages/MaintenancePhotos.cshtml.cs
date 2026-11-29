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
    public int LimitMb { get; private set; } = 5;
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
                Photos = data[0];
                LimitMb = (int)data[1].Rows[0][0]!;
                return Page();
            }
            if (data[0].Rows.FirstOrDefault() is not { } row) return NotFound();
            var bytes = await files.ReadPhotoAsync((Guid)row[0]!, (int)row[1]!, (string)row[2]!, token);
            if (bytes is null) return NotFound();
            return download ? File(bytes, "image/png", $"talep-{id}-fotograf-{photo}.png") : File(bytes, "image/png");
        }
        catch (SqlException ex) when (ex.Number == 52021) { return NotFound(); }
    }

    public async Task<IActionResult> OnPostAsync(int id, CancellationToken token)
    {
        if (!ModelState.IsValid || id < 1 || ImageUpload is null) return BadRequest(UiText.Message(HttpContext, "Fotoğraf seçilmelidir."));
        StoredDocument? stored = null;
        try
        {
            var scope = await ReadAsync(id, null, token);
            var limit = (int)scope[1].Rows[0][0]!;
            if (ImageUpload.Length > limit * 1048576L)
                throw new FormatException(UiText.Message(HttpContext, "Sitenin fotoğraf yükleme sınırı {0} MB.", limit));
            stored = await files.SavePhotoAsync(ImageUpload, token);
            await database.CallAsync("dbo.usp_WebAddMaintenancePhoto", token,
                Param("@ActorUserId", Actor), Param("@RequestId", id), Param("@StorageKey", stored.Key),
                Param("@Length", stored.Length), Param("@OriginalLength", (int)ImageUpload.Length), Param("@Hash", stored.Hash));
            Notice = "Fotoğraf eklendi.";
            return RedirectToPage(new { id });
        }
        catch (SqlException ex) when (ex.Number is 52021 or 53042 or 53047)
        {
            if (stored is not null) files.DeleteUnregisteredPhoto(stored.Key);
            if (ex.Number == 52021) return NotFound();
            Notice = ex.Number == 53042 ? "Bir talebe en fazla 12 fotoğraf eklenebilir." : "Sitenin fotoğraf yükleme sınırı aşıldı.";
            return RedirectToPage(new { id });
        }
        catch (FormatException ex)
        {
            Notice = ex.Message;
            return RedirectToPage(new { id });
        }
    }

    private Task<List<SqlResult>> ReadAsync(int id, int? photo, CancellationToken token) =>
        database.CallAsync("dbo.usp_WebMaintenancePhotos", token, Param("@ActorUserId", Actor),
            Param("@RequestId", id), Param("@AttachmentId", photo));
}
