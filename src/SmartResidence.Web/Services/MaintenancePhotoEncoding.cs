using SkiaSharp;

namespace SmartResidence.Web.Services;

internal static class MaintenancePhotoEncoding
{
    public static byte[] ConvertToPng(byte[] bytes)
    {
        var jpeg = bytes.AsSpan().StartsWith(new byte[] { 0xff, 0xd8, 0xff });
        var png = bytes.AsSpan().StartsWith(new byte[] { 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a });
        if (!jpeg && !png) throw new FormatException("Yalnızca geçerli JPG veya PNG dosyaları yüklenebilir.");

        using var input = SKData.CreateCopy(bytes);
        using var codec = SKCodec.Create(input);
        if (codec is null || codec.EncodedFormat is not (SKEncodedImageFormat.Jpeg or SKEncodedImageFormat.Png))
            throw new FormatException("Fotoğraf açılamadı.");

        var width = codec.Info.Width;
        var height = codec.Info.Height;
        if (width is < 1 or > 6000 || height is < 1 or > 6000 || (long)width * height > 20_000_000 || codec.FrameCount > 1)
            throw new FormatException("Fotoğraf boyutları çok büyük veya birden fazla kare içeriyor.");

        var sourceInfo = new SKImageInfo(width, height, SKColorType.Rgba8888, SKAlphaType.Premul);
        using var source = new SKBitmap(sourceInfo);
        if (codec.GetPixels(sourceInfo, source.GetPixels()) != SKCodecResult.Success)
            throw new FormatException("Fotoğraf piksel verisi okunamadı.");

        var orientation = codec.EncodedOrigin;
        var swapped = orientation is SKEncodedOrigin.LeftTop or SKEncodedOrigin.RightTop
            or SKEncodedOrigin.RightBottom or SKEncodedOrigin.LeftBottom;
        using var dest = new SKBitmap(swapped ? height : width, swapped ? width : height, SKColorType.Rgba8888, SKAlphaType.Premul);
        using (var canvas = new SKCanvas(dest))
        {
            canvas.Clear(SKColors.Transparent);
            canvas.SetMatrix(Transform(orientation, width, height));
            using var image = SKImage.FromBitmap(source);
            canvas.DrawImage(image, 0, 0, new SKSamplingOptions(SKFilterMode.Nearest));
        }

        // Piksel çıktısı özgün dosya ve EXIF alanlarını kopyalamaz.
        using var output = dest.Encode(SKEncodedImageFormat.Png, 100);
        if (output is null || output.Size is < 32 or > ProtectedDocuments.MaxBytes)
            throw new FormatException("Yeniden kodlanan fotoğraf boyutu geçersiz.");
        return output.ToArray();
    }

    private static SKMatrix Transform(SKEncodedOrigin origin, int width, int height) => origin switch
    {
        SKEncodedOrigin.TopRight => new SKMatrix(-1, 0, width, 0, 1, 0, 0, 0, 1),
        SKEncodedOrigin.BottomRight => new SKMatrix(-1, 0, width, 0, -1, height, 0, 0, 1),
        SKEncodedOrigin.BottomLeft => new SKMatrix(1, 0, 0, 0, -1, height, 0, 0, 1),
        SKEncodedOrigin.LeftTop => new SKMatrix(0, 1, 0, 1, 0, 0, 0, 0, 1),
        SKEncodedOrigin.RightTop => new SKMatrix(0, -1, height, 1, 0, 0, 0, 0, 1),
        SKEncodedOrigin.RightBottom => new SKMatrix(0, -1, height, -1, 0, width, 0, 0, 1),
        SKEncodedOrigin.LeftBottom => new SKMatrix(0, 1, 0, -1, 0, width, 0, 0, 1),
        _ => SKMatrix.Identity
    };
}
