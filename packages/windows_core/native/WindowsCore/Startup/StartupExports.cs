using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Startup;

// C ABI declared in src/startup.h. Keep both in sync.
public static unsafe class StartupExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_get_startup_task_state")]
    public static int GetState(IntPtr taskId, int* outState) =>
        ReturnState(outState, () => AppStartupTask.GetState(NativeCall.Text(taskId)));

    [UnmanagedCallersOnly(EntryPoint = "wc_set_startup_task_enabled")]
    public static int SetEnabled(IntPtr taskId, int isEnabled, int* outState) =>
        ReturnState(outState, () => AppStartupTask.SetEnabled(NativeCall.Text(taskId), isEnabled != 0));

    private static int ReturnState(int* output, Func<int> call)
    {
        if (output == null) return NativeErrors.InvalidArgument;
        var state = 0;
        var code = NativeCall.Run(() => state = call(), NativeErrors.StartupFailed);
        *output = code == NativeErrors.Success ? state : 0;
        return code;
    }
}
