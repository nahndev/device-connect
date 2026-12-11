using Windows.Data.Pdf;
using Windows.Graphics.Imaging;
using Windows.Storage;
using Windows.Storage.Streams;
using WindowsCore.Common;

namespace WindowsCore.Printer;

// Silent PDF printing: each page is rendered with Windows.Data.Pdf and drawn with GDI, fitted to the
// printable area (aspect ratio kept, centered) with the printer's default settings. Blocking.
public static unsafe class PdfPrinter
{
    private const double PdfDipsPerInch = 96;
    private const int MaxRenderDpi = 300;

    public static void Print(string printerName, string pdfPath)
    {
        var pdf = Load(pdfPath);
        using var document = new PrintDocument(printerName, Path.GetFileName(pdfPath));
        Gdi32.SetStretchBltMode(document.Dc, Gdi32.Halftone);
        for (uint index = 0; index < pdf.PageCount; index++)
        {
            using var page = pdf.GetPage(index);
            document.AddPage(() => DrawPage(document, page));
        }
        document.Finish();
    }

    private static PdfDocument Load(string pdfPath)
    {
        try
        {
            var file = StorageFile.GetFileFromPathAsync(Path.GetFullPath(pdfPath)).AsTask().GetAwaiter().GetResult();
            return PdfDocument.LoadFromFileAsync(file).AsTask().GetAwaiter().GetResult();
        }
        catch (Exception error) when (error is not NativeException)
        {
            throw new NativeException(NativeErrors.PdfInvalid, "Cannot open PDF");
        }
    }

    private static void DrawPage(PrintDocument document, PdfPage page)
    {
        var pageWidthInches = page.Size.Width / PdfDipsPerInch;
        var pageHeightInches = page.Size.Height / PdfDipsPerInch;
        var scale = Math.Min(document.Width / (pageWidthInches * document.DpiX), document.Height / (pageHeightInches * document.DpiY));
        var destWidth = (int)(pageWidthInches * document.DpiX * scale);
        var destHeight = (int)(pageHeightInches * document.DpiY * scale);
        var renderDpi = Math.Min(Math.Max(document.DpiX, document.DpiY), MaxRenderDpi);
        var renderWidth = (uint)Math.Max(1, pageWidthInches * renderDpi * scale);
        var renderHeight = (uint)Math.Max(1, pageHeightInches * renderDpi * scale);

        var pixels = Render(page, renderWidth, renderHeight);
        var header = new Gdi32.BitmapInfoHeader
        {
            Size = (uint)sizeof(Gdi32.BitmapInfoHeader),
            Width = (int)renderWidth,
            Height = -(int)renderHeight,
            Planes = 1,
            BitCount = 32,
            Compression = Gdi32.BiRgb,
        };
        fixed (byte* bits = pixels)
        {
            var lines = Gdi32.StretchDIBits(
                document.Dc,
                (document.Width - destWidth) / 2, (document.Height - destHeight) / 2, destWidth, destHeight,
                0, 0, (int)renderWidth, (int)renderHeight,
                bits, &header, Gdi32.DibRgbColors, Gdi32.SrcCopy);
            if (lines == 0 || lines == Gdi32.GdiError)
                throw new NativeException(NativeErrors.SpoolerFailed, "StretchDIBits failed");
        }
    }

    // Top-down BGRA pixels on a white background.
    private static byte[] Render(PdfPage page, uint width, uint height)
    {
        try
        {
            using var stream = new InMemoryRandomAccessStream();
            var options = new PdfPageRenderOptions
            {
                DestinationWidth = width,
                DestinationHeight = height,
                BitmapEncoderId = BitmapEncoder.BmpEncoderId,
            };
            page.RenderToStreamAsync(stream, options).AsTask().GetAwaiter().GetResult();
            var decoder = BitmapDecoder.CreateAsync(stream).AsTask().GetAwaiter().GetResult();
            var data = decoder.GetPixelDataAsync(
                BitmapPixelFormat.Bgra8,
                BitmapAlphaMode.Ignore,
                new BitmapTransform(),
                ExifOrientationMode.IgnoreExifOrientation,
                ColorManagementMode.DoNotColorManage).AsTask().GetAwaiter().GetResult();
            return data.DetachPixelData();
        }
        catch (Exception error) when (error is not NativeException)
        {
            throw new NativeException(NativeErrors.PdfInvalid, "Cannot render PDF page");
        }
    }
}
