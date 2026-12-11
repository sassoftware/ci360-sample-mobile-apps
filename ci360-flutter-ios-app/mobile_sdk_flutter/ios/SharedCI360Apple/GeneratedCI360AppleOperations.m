// Generated from shared/contracts/operation-catalog.json by
// tools/generate_mobile_assets.py. Do not edit.
#import "GeneratedCI360AppleOperations.h"

static NSDictionary<NSString *, NSNumber *> *CI360AppleOperations(void) {
    static NSDictionary<NSString *, NSNumber *> *operations;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        operations = @{
            @"sdk.initialize": @(CI360AppleActionSdkInitialize),
            @"sdk.shutdown": @(CI360AppleActionSdkShutdown),
            @"sdk.identity.attach": @(CI360AppleActionSdkIdentityAttach),
            @"sdk.identity.detach": @(CI360AppleActionSdkIdentityDetach),
            @"sdk.identity.detach-and-reinitialize": @(CI360AppleActionSdkIdentityDetachAndReinitialize),
            @"sdk.session.restart": @(CI360AppleActionSdkSessionRestart),
            @"sdk.device-id.reset": @(CI360AppleActionSdkDeviceIdReset),
            @"sdk.diagnostics.read": @(CI360AppleActionSdkDiagnosticsRead),
            @"sdk.event.send": @(CI360AppleActionSdkEventSend),
            @"sdk.page.track": @(CI360AppleActionSdkPageTrack),
            @"sdk.event.cart.send": @(CI360AppleActionSdkEventCartSend),
            @"sdk.content.load": @(CI360AppleActionSdkContentLoad),
            @"sdk.content.present": @(CI360AppleActionSdkContentPresent),
            @"sdk.spot.signal": @(CI360AppleActionSdkSpotSignal),
            @"sdk.messaging.register": @(CI360AppleActionSdkMessagingRegister),
            @"device.location.permissions": @(CI360AppleActionDeviceLocationPermissions),
            @"sdk.location.monitor": @(CI360AppleActionSdkLocationMonitor),
            @"storage.tenant.manage": @(CI360AppleActionStorageTenantManage),
            @"storage.spot-definitions.manage": @(CI360AppleActionStorageSpotDefinitionsManage),
            @"storage.debug-log.manage": @(CI360AppleActionStorageDebugLogManage),
            @"storage.notifications.manage": @(CI360AppleActionStorageNotificationsManage),
            @"sse.visitor.initialize": @(CI360AppleActionSseVisitorInitialize),
            @"sse.event.visitor.send": @(CI360AppleActionSseEventVisitorSend),
            @"sse.event.known-user.send": @(CI360AppleActionSseEventKnownUserSend),
            @"sse.identity.attach": @(CI360AppleActionSseIdentityAttach),
            @"sse.identity.detach": @(CI360AppleActionSseIdentityDetach),
            @"sse.content.fetch": @(CI360AppleActionSseContentFetch),
        };
    });
    return operations;
}

CI360AppleAction CI360AppleActionForOperation(NSString *operation) {
    NSNumber *value = CI360AppleOperations()[operation];
    return value == nil ? CI360AppleActionUnknown : value.integerValue;
}

NSSet<NSString *> *CI360AppleSupportedOperations(void) {
    return [NSSet setWithArray:CI360AppleOperations().allKeys];
}

static BOOL CI360AppleMatchesType(id value, NSString *type) {
    if ([type isEqualToString:@"string"]) return [value isKindOfClass:NSString.class];
    if ([type isEqualToString:@"object"]) return [value isKindOfClass:NSDictionary.class];
    if ([type isEqualToString:@"array"]) return [value isKindOfClass:NSArray.class];
    if ([type isEqualToString:@"boolean"]) return [value isKindOfClass:NSNumber.class];
    if ([type isEqualToString:@"integer"]) return [value isKindOfClass:NSNumber.class];
    return YES;
}

static NSString *CI360AppleValidateFields(
    NSDictionary<NSString *, id> *inputs,
    NSArray<NSString *> *required,
    NSDictionary<NSString *, NSString *> *types
) {
    for (NSString *name in required) {
        id value = inputs[name];
        BOOL emptyString = [value isKindOfClass:NSString.class] &&
            [(NSString *)value stringByTrimmingCharactersInSet:
                NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0;
        BOOL emptyCollection = [value respondsToSelector:@selector(count)] &&
            [value count] == 0;
        if (value == nil || value == NSNull.null || emptyString || emptyCollection) {
            return [NSString stringWithFormat:@"%@ is required.", name];
        }
    }
    for (NSString *name in types) {
        id value = inputs[name];
        if (value != nil && value != NSNull.null &&
            !CI360AppleMatchesType(value, types[name])) {
            return [NSString stringWithFormat:@"%@ must be %@.", name, types[name]];
        }
    }
    return nil;
}

NSString *CI360AppleValidateInputs(
    CI360AppleAction action,
    NSDictionary<NSString *, id> *inputs
) {
    switch (action) {
        case CI360AppleActionSdkInitialize:
            return CI360AppleValidateFields(
                inputs, @[],
                @{@"tenant": @"object"}
            );
        case CI360AppleActionSdkShutdown:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkIdentityAttach:
            return CI360AppleValidateFields(
                inputs, @[@"identityType", @"identityValue"],
                @{@"identityType": @"string", @"identityValue": @"string"}
            );
        case CI360AppleActionSdkIdentityDetach:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkIdentityDetachAndReinitialize:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkSessionRestart:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkDeviceIdReset:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkDiagnosticsRead:
            return CI360AppleValidateFields(
                inputs, @[],
                @{}
            );
        case CI360AppleActionSdkEventSend:
            return CI360AppleValidateFields(
                inputs, @[@"eventName", @"attributes"],
                @{@"eventName": @"string", @"attributes": @"object"}
            );
        case CI360AppleActionSdkPageTrack:
            return CI360AppleValidateFields(
                inputs, @[@"uri"],
                @{@"uri": @"string"}
            );
        case CI360AppleActionSdkEventCartSend:
            return CI360AppleValidateFields(
                inputs, @[@"eventName", @"attributes", @"cartItem"],
                @{@"eventName": @"string", @"attributes": @"object", @"cartItem": @"object"}
            );
        case CI360AppleActionSdkContentLoad:
            return CI360AppleValidateFields(
                inputs, @[@"spotId"],
                @{@"spotId": @"string", @"attributes": @"object"}
            );
        case CI360AppleActionSdkContentPresent:
            return CI360AppleValidateFields(
                inputs, @[@"spotId", @"presentation"],
                @{@"spotId": @"string", @"presentation": @"string"}
            );
        case CI360AppleActionSdkSpotSignal:
            return CI360AppleValidateFields(
                inputs, @[@"spotId", @"signal"],
                @{@"spotId": @"string", @"signal": @"string", @"taskId": @"string", @"creativeId": @"string", @"recGroup": @"string", @"requestId": @"string"}
            );
        case CI360AppleActionSdkMessagingRegister:
            return CI360AppleValidateFields(
                inputs, @[@"deviceToken"],
                @{@"deviceToken": @"string"}
            );
        case CI360AppleActionDeviceLocationPermissions:
            return CI360AppleValidateFields(
                inputs, @[],
                @{@"request": @"boolean"}
            );
        case CI360AppleActionSdkLocationMonitor:
            return CI360AppleValidateFields(
                inputs, @[@"enabled"],
                @{@"enabled": @"boolean"}
            );
        case CI360AppleActionStorageTenantManage:
            return CI360AppleValidateFields(
                inputs, @[@"command"],
                @{@"command": @"string", @"tenant": @"object", @"tenants": @"array"}
            );
        case CI360AppleActionStorageSpotDefinitionsManage:
            return CI360AppleValidateFields(
                inputs, @[@"command"],
                @{@"command": @"string", @"definitions": @"object"}
            );
        case CI360AppleActionStorageDebugLogManage:
            return CI360AppleValidateFields(
                inputs, @[@"command"],
                @{@"command": @"string", @"filter": @"string"}
            );
        case CI360AppleActionStorageNotificationsManage:
            return CI360AppleValidateFields(
                inputs, @[@"command"],
                @{@"command": @"string"}
            );
        case CI360AppleActionSseVisitorInitialize:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string"}
            );
        case CI360AppleActionSseEventVisitorSend:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken", @"visitorId", @"events"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string", @"visitorId": @"string", @"events": @"array"}
            );
        case CI360AppleActionSseEventKnownUserSend:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken", @"identityType", @"identityValue", @"events"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string", @"identityType": @"string", @"identityValue": @"string", @"events": @"array"}
            );
        case CI360AppleActionSseIdentityAttach:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken", @"visitorId", @"identityType", @"identityValue"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string", @"visitorId": @"string", @"identityType": @"string", @"identityValue": @"string"}
            );
        case CI360AppleActionSseIdentityDetach:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken", @"visitorId"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string", @"visitorId": @"string"}
            );
        case CI360AppleActionSseContentFetch:
            return CI360AppleValidateFields(
                inputs, @[@"gatewayHost", @"externalTenantId", @"bearerToken", @"identityType", @"identityValue", @"spotId"],
                @{@"gatewayHost": @"string", @"externalTenantId": @"string", @"bearerToken": @"string", @"identityType": @"string", @"identityValue": @"string", @"spotId": @"string"}
            );
        default:
            return @"Unknown canonical operation.";
    }
}
