using WindowsCore.Common;

namespace WindowsCore.Printer;

// One GDI print job on a printer with its default settings. Aborted when disposed before Finish.
internal sealed unsafe class PrintDocument : IDisposable
{
    private bool _isStarted;
    private bool _isFinished;

    public PrintDocument(string printerName, string documentName)
    {
        Dc = Gdi32.CreateDC("WINSPOOL", printerName, IntPtr.Zero, IntPtr.Zero);
        if (Dc == IntPtr.Zero) throw new NativeException(NativeErrors.PrinterNotFound, "Printer not found");
        fixed (char* name = documentName)
        {
            var info = new Gdi32.DocInfo { Size = sizeof(Gdi32.DocInfo), DocName = name };
            if (Gdi32.StartDoc(Dc, &info) <= 0) throw Spooler("StartDoc failed");
        }
        _isStarted = true;
        Width = Gdi32.GetDeviceCaps(Dc, Gdi32.HorzRes);
        Height = Gdi32.GetDeviceCaps(Dc, Gdi32.VertRes);
        DpiX = Gdi32.GetDeviceCaps(Dc, Gdi32.LogPixelsX);
        DpiY = Gdi32.GetDeviceCaps(Dc, Gdi32.LogPixelsY);
    }

    public IntPtr Dc { get; }

    // Printable area in device pixels.
    public int Width { get; }
    public int Height { get; }
    public int DpiX { get; }
    public int DpiY { get; }

    public void AddPage(Action draw)
    {
        if (Gdi32.StartPage(Dc) <= 0) throw Spooler("StartPage failed");
        draw();
        if (Gdi32.EndPage(Dc) <= 0) throw Spooler("EndPage failed");
    }

    public void Finish()
    {
        if (Gdi32.EndDoc(Dc) <= 0) throw Spooler("EndDoc failed");
        _isFinished = true;
    }

    public void Dispose()
    {
        if (_isStarted && !_isFinished) Gdi32.AbortDoc(Dc);
        Gdi32.DeleteDC(Dc);
    }

    private static NativeException Spooler(string message) => new(NativeErrors.SpoolerFailed, message);
}
