using WindowsCore.Common;

namespace WindowsCore.Printer;

// Silent PDF printing to a named printer. Blocking: the app calls it off the UI isolate.
public static class PdfPrinter
{
    // Returns 0 on success, otherwise an error code.
    public static int Print(string printerName, string pdfPath) => NativeErrors.NotImplemented;
}
