using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Printer;

// C ABI declared in src/printer.h. Keep both in sync.
// Entry points only: marshal arguments and delegate to one class per use in this folder.
public static unsafe class PrinterExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_list_printers")]
    public static int ListPrinters(IntPtr* outJson) =>
        NativeCall.ReturnString(outJson, PrinterDiscovery.ListJson, NativeErrors.SpoolerFailed);

    [UnmanagedCallersOnly(EntryPoint = "wc_wait_printer_change")]
    public static int WaitPrinterChange(int timeoutMs, int* outChanged)
    {
        if (outChanged == null) return NativeErrors.InvalidArgument;
        var isChanged = false;
        var code = NativeCall.Run(() => isChanged = PrinterWatcher.Wait(timeoutMs), NativeErrors.SpoolerFailed);
        *outChanged = isChanged ? 1 : 0;
        return code;
    }

    [UnmanagedCallersOnly(EntryPoint = "wc_print_pdf")]
    public static int PrintPdf(IntPtr printerName, IntPtr pdfPath) => NativeCall.Run(
        () => PdfPrinter.Print(NativeCall.Text(printerName), NativeCall.Text(pdfPath)),
        NativeErrors.SpoolerFailed);
}
