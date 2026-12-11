using WindowsCore.Common;

namespace WindowsCore.Printer;

// Waits for printer changes on the local print server. The notification handle is kept open
// between calls, so changes that happen while the app is busy are reported on the next wait.
public static unsafe class PrinterWatcher
{
    private const uint WaitObject0 = 0;
    private const uint WaitTimeout = 0x102;
    private static readonly IntPtr InvalidHandle = -1;
    private static readonly Lock Gate = new();
    private static IntPtr _server;
    private static IntPtr _change;

    // True when something changed, false on timeout.
    public static bool Wait(int timeoutMs)
    {
        var change = Notification();
        var result = Winspool.WaitForSingleObject(change, (uint)Math.Max(0, timeoutMs));
        if (result == WaitTimeout) return false;
        if (result != WaitObject0) throw new NativeException(NativeErrors.SpoolerFailed, "Wait failed");
        uint kind;
        if (!Winspool.FindNextPrinterChangeNotification(change, &kind, IntPtr.Zero, IntPtr.Zero))
            throw new NativeException(NativeErrors.SpoolerFailed, "FindNextPrinterChangeNotification failed");
        return true;
    }

    private static IntPtr Notification()
    {
        lock (Gate)
        {
            if (_change != IntPtr.Zero) return _change;
            IntPtr server;
            if (!Winspool.OpenPrinter(null, &server, IntPtr.Zero))
                throw new NativeException(NativeErrors.SpoolerFailed, "OpenPrinter failed");
            var change = Winspool.FindFirstPrinterChangeNotification(server, Winspool.PrinterChangePrinter, 0, IntPtr.Zero);
            if (change == InvalidHandle)
            {
                Winspool.ClosePrinter(server);
                throw new NativeException(NativeErrors.SpoolerFailed, "FindFirstPrinterChangeNotification failed");
            }
            _server = server;
            _change = change;
            return change;
        }
    }
}
