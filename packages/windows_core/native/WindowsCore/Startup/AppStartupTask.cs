using Windows.ApplicationModel;
using WindowsCore.Common;

namespace WindowsCore.Startup;

// MSIX startup task (manifest uap5:StartupTask). Needs package identity: unpackaged runs get NotPackaged.
public static class AppStartupTask
{
    public static int GetState(string taskId) => (int)Find(taskId).State;

    // Desktop apps are enabled without a prompt; a task disabled by the user or by policy stays as it is.
    public static int SetEnabled(string taskId, bool isEnabled)
    {
        var task = Find(taskId);
        if (!isEnabled)
        {
            if (task.State == StartupTaskState.Enabled) task.Disable();
            return (int)task.State;
        }
        return task.State == StartupTaskState.Disabled
            ? (int)task.RequestEnableAsync().AsTask().GetAwaiter().GetResult()
            : (int)task.State;
    }

    private static StartupTask Find(string taskId)
    {
        if (!Kernel32.HasPackageIdentity())
            throw new NativeException(NativeErrors.NotPackaged, "No package identity");
        return StartupTask.GetAsync(taskId).AsTask().GetAwaiter().GetResult();
    }
}
