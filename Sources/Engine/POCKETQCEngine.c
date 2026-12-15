#include "POCKETQCEngine.h"
#include <stdio.h>

#ifndef POCKET_PC_QEMU_RUNTIME
#define POCKET_PC_QEMU_RUNTIME 0
#endif

int pocketpc_qemu_is_linked(void) {
    return POCKET_PC_QEMU_RUNTIME;
}

const char *pocketpc_qemu_backend_status(void) {
#if POCKET_PC_QEMU_RUNTIME
    return "QEMU TCTI runtime linked";
#else
    return "QEMU TCTI runtime is not linked";
#endif
}

int pocketpc_qemu_start(const char *configuration_json, char *error_buffer, size_t error_capacity) {
    (void)configuration_json;
    if (error_buffer != NULL && error_capacity > 0) {
        snprintf(error_buffer, error_capacity,
                 "The QEMU TCTI framework has not been built and linked yet.");
    }
    return -1001;
}

int pocketpc_qemu_pause(void) { return -1001; }
int pocketpc_qemu_resume(void) { return -1001; }
int pocketpc_qemu_stop(void) { return -1001; }
