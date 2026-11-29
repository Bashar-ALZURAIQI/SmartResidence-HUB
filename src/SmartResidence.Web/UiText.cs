using System.Globalization;
using System.Resources;
using Microsoft.Extensions.Localization;

namespace SmartResidence.Web;

public sealed class UiText
{
    public static readonly string[] Cultures = ["tr-TR", "en-US", "ar-EG"];
    private static readonly ResourceManager Resources = new("SmartResidence.Web.Resources.UiText", typeof(UiText).Assembly);

    public static string CultureLabel(string culture, string key) =>
        Resources.GetString(key, CultureInfo.GetCultureInfo(culture)) ?? culture;

    public static string Message(HttpContext context, string key) =>
        context.RequestServices.GetRequiredService<IStringLocalizer<UiText>>()[key].Value;

    public static string Message(HttpContext context, string key, params object[] arguments) =>
        context.RequestServices.GetRequiredService<IStringLocalizer<UiText>>()[key, arguments].Value;
}
