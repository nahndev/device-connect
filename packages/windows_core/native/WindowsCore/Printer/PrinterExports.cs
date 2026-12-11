using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Printer;

// C ABI declared in src/printer.h. Keep both in sync.
// Entry points only: marshal arguments and delegate to one class per use in this folder.
public static class PrinterExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_list_printers")]
    public static IntPtr ListPrinters() => Marshal.StringToCoTaskMemUTF8(PrinterDiscovery.ListJson());

    [UnmanagedCallersOnly(EntryPoint = "wc_print_pdf")]
    public static int PrintPdf(IntPtr printerName, IntPtr pdfPath) =>
        PdfPrinter.Print(Marshal.PtrToStringUTF8(printerName) ?? "", Marshal.PtrToStringUTF8(pdfPath) ?? "");

    [UnmanagedCallersOnly(EntryPoint = "wc_print_test_page")]
    public static int PrintTestPage(IntPtr printerName) => Run(printerName, TestPagePrinter.Print);

    private static int Run(IntPtr printerName, Func<string, int> call)
    {
        try
        {
            var name = Marshal.PtrToStringUTF8(printerName);
            if (string.IsNullOrEmpty(name)) return NativeErrors.InvalidArgument;
            return call(name);
        }
        catch
        {
            return NativeErrors.PrintFailed;
        }
    }
}
