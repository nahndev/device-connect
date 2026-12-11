using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Printer;

// Prints a sample page via GDI to confirm a printer works. Blocking: the app calls it off the UI isolate.
public static class TestPagePrinter
{
    private const string DocumentName = "Leaneo Connect test page";
    private const string PageText = "Leaneo Connect - test page";

    // Returns 0 on success, otherwise an error code.
    public static int Print(string printerName)
    {
        var hdc = Gdi32.CreateDC(null, printerName, null, IntPtr.Zero);
        if (hdc == IntPtr.Zero) return NativeErrors.PrinterNotFound;

        var docName = Marshal.StringToHGlobalUni(DocumentName);
        try
        {
            var docInfo = new Gdi32.DocInfo { Size = Marshal.SizeOf<Gdi32.DocInfo>(), DocName = docName };
            if (Gdi32.StartDoc(hdc, in docInfo) <= 0) return NativeErrors.PrintFailed;

            if (Gdi32.StartPage(hdc) <= 0)
            {
                Gdi32.EndDoc(hdc);
                return NativeErrors.PrintFailed;
            }

            var isPrinted = Gdi32.TextOut(hdc, 100, 100, PageText, PageText.Length);

            Gdi32.EndPage(hdc);
            Gdi32.EndDoc(hdc);
            return isPrinted ? NativeErrors.Success : NativeErrors.PrintFailed;
        }
        finally
        {
            Marshal.FreeHGlobal(docName);
            Gdi32.DeleteDC(hdc);
        }
    }
}
