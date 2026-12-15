import Foundation

enum QEMUBackendStatus {
    static var isLinked: Bool {
        pocketpc_qemu_is_linked() == 1
    }

    static var description: String {
        guard let pointer = pocketpc_qemu_backend_status() else {
            return "QEMU backend status unavailable"
        }
        return String(cString: pointer)
    }
}
