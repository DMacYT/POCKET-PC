#ifndef POCKET_PC_QEMU_ENGINE_H
#define POCKET_PC_QEMU_ENGINE_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Returns 1 only when the TCTI QEMU runtime is linked into this app.
int pocketpc_qemu_is_linked(void);

/// Human-readable backend status. The returned string is static and must not be freed.
const char *pocketpc_qemu_backend_status(void);

/// Starts the embedded QEMU runtime. Not implemented until the QEMU framework is linked.
int pocketpc_qemu_start(const char *configuration_json, char *error_buffer, size_t error_capacity);

/// Lifecycle calls are reserved for the native QEMU integration.
int pocketpc_qemu_pause(void);
int pocketpc_qemu_resume(void);
int pocketpc_qemu_stop(void);

#ifdef __cplusplus
}
#endif

#endif
