using System.Globalization;
using MigraDoc.DocumentObjectModel;
using MigraDoc.DocumentObjectModel.Tables;
using MigraDoc.Rendering;
using PdfSharp.Fonts;
using SmartResidence.Web.Data;
using SmartResidence.Web.Models;

namespace SmartResidence.Web.Services;

public static class ReportPdf
{
    private static readonly Color Ink = Color.FromRgb(16, 42, 67);
    private static readonly Color Muted = Color.FromRgb(66, 87, 108);
    private static readonly Color Tint = Color.FromRgb(233, 241, 250);

    static ReportPdf() => GlobalFontSettings.UseWindowsFontsUnderWindows = true;

    public static byte[] Create(SqlResult report, string title, string site, string filters, DateTime created, string logo)
    {
        var culture = CultureInfo.GetCultureInfo("tr-TR");
        var document = new Document();
        document.Info.Title = title;
        document.Info.Author = "SmartResidence HUB";
        var normal = document.Styles[StyleNames.Normal]!;
        normal.Font.Name = "Arial";
        normal.Font.Size = 9;
        normal.Font.Color = Ink;
        var section = document.AddSection();
        section.PageSetup.PageFormat = PageFormat.A4;
        section.PageSetup.Orientation = Orientation.Landscape;
        section.PageSetup.LeftMargin = Unit.FromCentimeter(1.5);
        section.PageSetup.RightMargin = Unit.FromCentimeter(1.5);
        section.PageSetup.TopMargin = Unit.FromCentimeter(1.6);
        section.PageSetup.BottomMargin = Unit.FromCentimeter(1.8);

        var brand = section.AddParagraph();
        brand.Format.Font.Bold = true;
        brand.AddImage(logo).Width = Unit.FromCentimeter(0.8);
        brand.AddText("  SmartResidence HUB");

        var heading = section.AddParagraph(title);
        heading.Format.Font.Size = 20;
        heading.Format.Font.Bold = true;
        heading.Format.SpaceBefore = Unit.FromPoint(8);
        heading.Format.SpaceAfter = Unit.FromPoint(5);
        section.AddParagraph($"Site: {site}").Format.Font.Bold = true;
        foreach (var line in filters.Split('\n'))
            section.AddParagraph(line).Format.Font.Color = Muted;
        section.AddParagraph($"Oluşturulma tarihi: {created.ToString("dd.MM.yyyy HH:mm", culture)} (UTC+3)")
            .Format.SpaceAfter = Unit.FromPoint(10);

        var footer = section.Footers.Primary.AddParagraph("SmartResidence HUB  ·  Sayfa ");
        footer.Format.Alignment = ParagraphAlignment.Right;
        footer.Format.Font.Color = Muted;
        footer.AddPageField();
        footer.AddText(" / ");
        footer.AddNumPagesField();

        var table = section.AddTable();
        table.Borders.Color = Color.FromRgb(195, 210, 224);
        table.Borders.Width = Unit.FromPoint(0.4);
        var widths = report.Columns.Select(column => Math.Max(10, TableView.Column(column).Length)).ToArray();
        var widthSum = widths.Sum();
        foreach (var width in widths)
            table.AddColumn(Unit.FromCentimeter(26.5 * width / widthSum));

        var header = table.AddRow();
        header.HeadingFormat = true;
        header.Format.Font.Bold = true;
        header.Shading.Color = Tint;
        for (var index = 0; index < report.Columns.Length; index++)
            AddCell(header.Cells[index], TableView.Column(report.Columns[index]), false);

        foreach (var values in report.Rows)
        {
            var row = table.AddRow();
            for (var index = 0; index < values.Length; index++)
                AddCell(row.Cells[index], Format(values[index], report.Columns[index], culture), values[index] is decimal);
        }

        if (report.Rows.Count == 0)
            section.AddParagraph("Bu seçim için kayıt bulunamadı.");

        if (ReportSpreadsheet.MonetaryColumns.Overlaps(report.Columns))
        {
            var total = table.AddRow();
            total.Shading.Color = Tint;
            total.Format.Font.Bold = true;
            for (var index = 0; index < report.Columns.Length; index++)
            {
                var column = report.Columns[index];
                if (ReportSpreadsheet.MonetaryColumns.Contains(column))
                    AddCell(total.Cells[index], Format(report.Rows.Sum(row => (decimal?)row[index] ?? 0m), column, culture), true);
                else if (index == 0)
                    AddCell(total.Cells[index], "Toplam", false);
            }
        }

        var renderer = new PdfDocumentRenderer { Document = document };
        renderer.RenderDocument();
        using var output = new MemoryStream();
        renderer.PdfDocument.Save(output, false);
        return output.ToArray();
    }

    private static string Format(object? value, string column, CultureInfo culture) => value switch
    {
        decimal amount => amount.ToString("N2", culture) + " TRY",
        _ => TableView.Display(value, column)
    };

    private static void AddCell(Cell cell, string text, bool numeric)
    {
        cell.VerticalAlignment = VerticalAlignment.Center;
        var paragraph = cell.AddParagraph(text);
        paragraph.Format.SpaceBefore = Unit.FromPoint(3);
        paragraph.Format.SpaceAfter = Unit.FromPoint(3);
        if (numeric) paragraph.Format.Alignment = ParagraphAlignment.Right;
    }
}
