// Generated from shared/contracts/operation-catalog.json by
// tools/generate_mobile_assets.py. Do not edit.
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, CI360AppleAction) {
    CI360AppleActionUnknown = -1,
    CI360AppleActionSdkInitialize = 0,
    CI360AppleActionSdkShutdown = 1,
    CI360AppleActionSdkIdentityAttach = 2,
    CI360AppleActionSdkIdentityDetach = 3,
    CI360AppleActionSdkIdentityDetachAndReinitialize = 4,
    CI360AppleActionSdkSessionRestart = 5,
    CI360AppleActionSdkDeviceIdReset = 6,
    CI360AppleActionSdkDiagnosticsRead = 7,
    CI360AppleActionSdkEventSend = 8,
    CI360AppleActionSdkPageTrack = 9,
    CI360AppleActionSdkEventCartSend = 10,
    CI360AppleActionSdkContentLoad = 11,
    CI360AppleActionSdkContentPresent = 12,
    CI360AppleActionSdkSpotSignal = 13,
    CI360AppleActionSdkMessagingRegister = 14,
    CI360AppleActionDeviceLocationPermissions = 15,
    CI360AppleActionSdkLocationMonitor = 16,
    CI360AppleActionStorageTenantManage = 17,
    CI360AppleActionStorageSpotDefinitionsManage = 18,
    CI360AppleActionStorageDebugLogManage = 19,
    CI360AppleActionStorageNotificationsManage = 20,
    CI360AppleActionSseVisitorInitialize = 21,
    CI360AppleActionSseEventVisitorSend = 22,
    CI360AppleActionSseEventKnownUserSend = 23,
    CI360AppleActionSseIdentityAttach = 24,
    CI360AppleActionSseIdentityDetach = 25,
    CI360AppleActionSseContentFetch = 26,
};

FOUNDATION_EXPORT CI360AppleAction CI360AppleActionForOperation(
    NSString *operation
);
FOUNDATION_EXPORT NSSet<NSString *> *CI360AppleSupportedOperations(void);
FOUNDATION_EXPORT NSString * _Nullable CI360AppleValidateInputs(
    CI360AppleAction action,
    NSDictionary<NSString *, id> *inputs
);

NS_ASSUME_NONNULL_END
