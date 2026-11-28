using Microsoft.Extensions.Localization;

namespace SmartResidence.Web;

public sealed class UiText
{
    public static readonly string[] Cultures = ["tr-TR", "en-US", "ar-EG"];

    public static string Message(HttpContext context, string key) =>
        context.RequestServices.GetRequiredService<IStringLocalizer<UiText>>()[key].Value;
}
