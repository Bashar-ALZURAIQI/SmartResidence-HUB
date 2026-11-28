using System.Globalization;
using DocumentFormat.OpenXml;
using DocumentFormat.OpenXml.Packaging;
using DocumentFormat.OpenXml.Spreadsheet;
using SmartResidence.Web.Data;
using SmartResidence.Web.Models;

namespace SmartResidence.Web.Services;

public static class ReportSpreadsheet
{
    internal static readonly HashSet<string> MonetaryColumns = new(StringComparer.Ordinal)
        { "OutstandingDebt", "LateFeeReviewAmount", "AccruedAmount", "CollectedAmount", "TotalAmount", "Anapara", "Gecikme bedeli" };

    public static byte[] Create(SqlResult report, string title, string site, string filters, DateTime created)
    {
        using var output = new MemoryStream();
        using (var file = SpreadsheetDocument.Create(output, SpreadsheetDocumentType.Workbook))
        {
            var book = file.AddWorkbookPart();
            book.Workbook = new Workbook();
            var styles = book.AddNewPart<WorkbookStylesPart>();
            styles.Stylesheet = new Stylesheet(
                new NumberingFormats(
                    new NumberingFormat { NumberFormatId = 164, FormatCode = "#,##0.00 \"TRY\"" },
                    new NumberingFormat { NumberFormatId = 165, FormatCode = "dd.mm.yyyy hh:mm" },
                    new NumberingFormat { NumberFormatId = 166, FormatCode = "dd.mm.yyyy" }) { Count = 3 },
                new Fonts(new Font(), new Font(new Bold())) { Count = 2 },
                new Fills(new Fill(new PatternFill { PatternType = PatternValues.None }),
                    new Fill(new PatternFill { PatternType = PatternValues.Gray125 })) { Count = 2 },
                new Borders(new Border()) { Count = 1 },
                new CellStyleFormats(new CellFormat()) { Count = 1 },
                new CellFormats(new CellFormat(),
                    new CellFormat { FontId = 1, ApplyFont = true },
                    new CellFormat { NumberFormatId = 164, ApplyNumberFormat = true },
                    new CellFormat { NumberFormatId = 165, ApplyNumberFormat = true },
                    new CellFormat { NumberFormatId = 166, ApplyNumberFormat = true }) { Count = 5 });
            var part = book.AddNewPart<WorksheetPart>();
            var columns = new Columns(report.Columns.Select((column, index) => new Column
            {
                Min = (uint)index + 1, Max = (uint)index + 1,
                Width = Math.Max(16, TableView.Column(column).Length + 4), CustomWidth = true
            }));
            var data = new SheetData();
            data.Append(new Row(Text(title, 1)), new Row(Text(site)), new Row(Text(filters)),
                new Row(Text("Oluşturulma tarihi"), Value(created, "OpenedAt")), new Row(report.Columns.Select(column => Text(TableView.Column(column), 1))));
            foreach (var row in report.Rows)
                data.AppendChild(new Row(row.Select((value, index) => Value(value, report.Columns[index]))));

            if (MonetaryColumns.Overlaps(report.Columns))
            {
                data.AppendChild(new Row(report.Columns.Select((column, index) => MonetaryColumns.Contains(column)
                    ? Value(report.Rows.Sum(row => (decimal?)row[index] ?? 0m), column)
                    : Text(index == 0 ? "Toplam" : "" , 1))));
            }

            part.Worksheet = new Worksheet(columns, data,
                new AutoFilter { Reference = $"A5:{ColumnName(report.Columns.Length)}{5 + report.Rows.Count}" });
            book.Workbook.AppendChild(new Sheets(new Sheet { Id = book.GetIdOfPart(part), SheetId = 1, Name = "Rapor" }));
        }
        return output.ToArray();
    }

    private static Cell Text(string text, uint style = 0) => new()
    {
        DataType = CellValues.InlineString, StyleIndex = style,
        InlineString = new InlineString(new Text(text) { Space = SpaceProcessingModeValues.Preserve })
    };

    private static Cell Value(object? value, string column) => value switch
    {
        decimal amount => Number(amount.ToString(CultureInfo.InvariantCulture), 2),
        int number => Number(number.ToString(CultureInfo.InvariantCulture)),
        DateTime date when date >= new DateTime(1900, 3, 1) => Number(
            date.ToOADate().ToString("R", CultureInfo.InvariantCulture), column == "OpenedAt" ? 3u : 4u),
        _ => Text(TableView.Display(value, column))
    };

    private static Cell Number(string value, uint style = 0) => new()
    {
        DataType = CellValues.Number, CellValue = new CellValue(value), StyleIndex = style
    };

    private static string ColumnName(int index)
    {
        var name = "";
        for (; index > 0; index = (index - 1) / 26)
            name = (char)('A' + (index - 1) % 26) + name;
        return name;
    }
}
