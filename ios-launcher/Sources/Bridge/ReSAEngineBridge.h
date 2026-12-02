#ifndef RESA_ENGINE_BRIDGE_H
#define RESA_ENGINE_BRIDGE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Verified against alyn_resa.framework (v1.2.2 ARM64):
// _ReSAIOSHostStart validates struct_size >= 0x50 (80) and reads extended
// launch proof fields when struct_size >= 0x68 (104).
typedef struct ReSAIOSStartParams {
    uint32_t struct_size;        // 0x00: sizeof(ReSAIOSStartParams) == 104
    uint32_t _pad0;              // 0x04: 0
    const char *documents_root;  // 0x08: non-empty absolute path matching ReSAIOSConfigureDocumentsRoot
    const char *nickname;        // 0x10: non-empty player nickname (e.g. "Minh_Khang")
    const char *host;            // 0x18: server host/IP (non-empty when singleplayer == 0; NULL when singleplayer == 1)
    const char *password;        // 0x20: server password (nullable or "")
    const char *server_name;     // 0x28: display server name (nullable or "")
    const char *session_token;   // 0x30: optional session token (nullable or "")
    int32_t port;                // 0x38: 1..65535 when singleplayer == 0; 0 when singleplayer == 1
    uint8_t singleplayer;        // 0x3c: 0 = multiplayer, 1 = singleplayer
    uint8_t _pad1[3];            // 0x3d: 0
    int64_t _reserved0;          // 0x40: 0
    int64_t session_expires_at;  // 0x48: 0
    const char *launch_proof;    // 0x50: nullable or ""
    const char *launch_nonce;    // 0x58: nullable or ""
    int64_t launch_unix_seconds; // 0x60: unix timestamp or 0
} ReSAIOSStartParams;

_Static_assert(sizeof(ReSAIOSStartParams) == 104, "ReSAIOSStartParams must be 104 bytes (0x68)");

// Verified against _ReSAIOSHostCopyStatus (requires status_size >= 28 / 0x1c).
typedef struct ReSAIOSHostStatus {
    uint32_t struct_size;        // 0x00: 28
    uint32_t abi_version;        // 0x04: 2
    uint32_t engine_abi_version; // 0x08: 2 when available
    uint32_t state;              // 0x0c: host state enum (0..10)
    uint32_t last_error;         // 0x10: last error code
    uint8_t can_start;           // 0x14: non-zero when startable
    uint8_t is_active;           // 0x15: non-zero while starting/running
    uint8_t has_session;         // 0x16: non-zero when session is active
    uint8_t _flag;               // 0x17: internal flag
    uint32_t _reserved;          // 0x18: 0
} ReSAIOSHostStatus;

_Static_assert(sizeof(ReSAIOSHostStatus) == 28, "ReSAIOSHostStatus must be 28 bytes (0x1c)");

typedef enum ReSAIOSStartResult {
    ReSAIOSStartResultOK = 0,
    ReSAIOSStartResultInvalidParams = 1,
    ReSAIOSStartResultNotConfigured = 2,
    ReSAIOSStartResultRootMismatch = 3,
    ReSAIOSStartResultEngineUnavailable = 4,
    ReSAIOSStartResultAlreadyRunning = 5,
    ReSAIOSStartResultDispatchFailed = 6
} ReSAIOSStartResult;

// Exported C ABI from alyn_resa.framework
bool ReSAIOSConfigureDocumentsRoot(const char *documents_root);
bool ReSAIOSBootstrapReady(void);
bool ReSAIOSEngineAvailable(void);
const char *ReSAIOSBootstrapStatus(void);
size_t ReSAIOSCopyDocumentsRoot(char *buffer, size_t buffer_size);

bool ReSAIOSHostCopyStatus(ReSAIOSHostStatus *out_status, size_t status_size);
uint64_t ReSAIOSHostRunGeneration(void);
const char *ReSAIOSHostStateToken(uint32_t state);
bool ReSAIOSHostCanStart(void);
int32_t ReSAIOSHostStart(const ReSAIOSStartParams *params);
bool ReSAIOSHostRequestStop(void);
const void *ReSAIOSEngineGetApi(uint32_t abi_version);

#ifdef __cplusplus
}
#endif

#endif /* RESA_ENGINE_BRIDGE_H */
