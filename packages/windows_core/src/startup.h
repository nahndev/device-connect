#ifndef WINDOWS_CORE_STARTUP_H
#define WINDOWS_CORE_STARTUP_H

#include <stdint.h>

// native/WindowsCore/Startup

// MSIX startup task states (Windows.ApplicationModel.StartupTaskState).
#define WC_STARTUP_DISABLED 0
#define WC_STARTUP_DISABLED_BY_USER 1
#define WC_STARTUP_ENABLED 2
#define WC_STARTUP_DISABLED_BY_POLICY 3
#define WC_STARTUP_ENABLED_BY_POLICY 4

// Reads the state of the startup task task_id of the app package. Returns 0 on success, otherwise an error code
// (-9 when the app does not run from an MSIX package).
int32_t wc_get_startup_task_state(const char *task_id, int32_t *out_state);

// Enables (is_enabled = 1) or disables (0) the startup task, then returns its new state in *out_state.
// A task disabled by the user or by policy is not changed: *out_state says why.
int32_t wc_set_startup_task_enabled(const char *task_id, int32_t is_enabled, int32_t *out_state);

#endif
