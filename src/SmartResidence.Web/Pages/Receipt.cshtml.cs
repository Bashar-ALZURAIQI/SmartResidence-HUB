using System.Globalization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using SmartResidence.Web.Data;
using SmartResidence.Web.Models;
using SmartResidence.Web.Services;
using static SmartResidence.Web.Data.SqlGateway;

namespace SmartResidence.Web.Pages;

public sealed class ReceiptModel(SqlGateway database, IWebHostEnvironment environment) : PageModel
{
    public SqlResult Summary { get; private set; } = SqlResult.Empty;
    public SqlResult Allocations { get; private set; } = SqlResult.Empty;
    public string Number => (string)Summary.Rows[0][0]!;
    public string Site => (string)Summary.Rows[0][1]!;
    public decimal Principal => Allocations.Rows.Sum(row => (decimal)row[2]!);
    public decimal LateFee => Allocations.Rows.Sum(row => (decimal)row[3]!);
    public const string Disclaimer = "Site yönetimi ödeme kaydıdır. Resmi fatura veya e-Fatura değildir.";

    public async Task<IActionResult> OnGetAsync(int id, string? download, CancellationToken token)
    {
        if (!ModelState.IsValid || id < 1 || download is not (null or "pdf")) return NotFound();
        var result = await database.CallAsync("dbo.usp_WebPaymentReceipt", token,
            Param("@ActorUserId", AccountService.Actor(User)), Param("@PaymentId", id));
        Summary = result[0];
        if (Summary.Rows.Count == 0) return NotFound();
        Allocations = result[1];
        Response.Headers.CacheControl = "no-store";
        if (download is null) return Page();
        var culture = CultureInfo.GetCultureInfo("tr-TR");
        var receipt = Summary.Rows[0];
        string[] lines =
        [
            $"Bağımsız bölüm: {receipt[2]}",
            $"Ödeme tarihi: {TableView.Display(receipt[3])}",
            $"Yöntem: {receipt[5]}",
            $"Tutar: {((decimal)receipt[4]!).ToString("N2", culture)} TRY",
            $"Kaydeden kullanıcı kimliği: {receipt[6]}",
            Disclaimer
        ];
        return File(ReportPdf.Create(Allocations, $"Ödeme makbuzu {Number}", Site, string.Join("\n", lines),
            DateTime.UtcNow.AddHours(3), Path.Combine(environment.WebRootPath, "brand-print.png")), "application/pdf", $"{Number}.pdf");
    }
}
