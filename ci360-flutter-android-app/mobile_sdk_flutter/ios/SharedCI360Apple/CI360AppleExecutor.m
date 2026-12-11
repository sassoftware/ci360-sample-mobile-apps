#import "CI360AppleExecutor.h"

#import <SASCollector/SASCollector.h>

NSErrorDomain const CI360AppleExecutorErrorDomain = @"CI360AppleExecutor";

NSString * const CI360AppleRuntimeEffectActiveConfiguration =
    @"ACTIVE_CONFIGURATION_READ";
NSString * const CI360AppleRuntimeEffectStorageTenantManage =
    @"STORAGE_TENANT_MANAGE";
NSString * const CI360AppleRuntimeEffectStorageSpotDefinitionsManage =
    @"STORAGE_SPOT_DEFINITIONS_MANAGE";
NSString * const CI360AppleRuntimeEffectStorageDebugLogManage =
    @"STORAGE_DEBUG_LOG_MANAGE";
NSString * const CI360AppleRuntimeEffectStorageNotificationsManage =
    @"STORAGE_NOTIFICATIONS_MANAGE";
NSString * const CI360AppleRuntimeEffectPresentContent =
    @"PRESENT_CONTENT";
NSString * const CI360AppleRuntimeEffectSdkDisabledStateWrite =
    @"SDK_DISABLED_STATE_WRITE";

typedef NS_ENUM(NSInteger, CI360AppleOutcome) {
    CI360AppleOutcomeCompleted,
    CI360AppleOutcomeQueued,
    CI360AppleOutcomeRequested,
    CI360AppleOutcomeInvoked,
};

static NSString *CI360AppleOutcomeValue(CI360AppleOutcome outcome) {
    switch (outcome) {
        case CI360AppleOutcomeQueued: return @"queued";
        case CI360AppleOutcomeRequested: return @"requested";
        case CI360AppleOutcomeInvoked: return @"invoked";
        default: return @"completed";
    }
}

static NSError *CI360AppleError(
    NSString *code,
    NSString *message,
    NSDictionary<NSString *, id> *details
) {
    NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithDictionary:
        details ?: @{}];
    userInfo[NSLocalizedDescriptionKey] =
        message.length > 0 ? message : @"CI360 operation failed.";
    userInfo[@"code"] = code.length > 0 ? code : @"ci360_operation_failed";
    return [NSError errorWithDomain:CI360AppleExecutorErrorDomain
                               code:1
                           userInfo:userInfo];
}

static NSString *CI360AppleText(
    NSDictionary<NSString *, id> *values,
    NSString *key
) {
    id value = values[key];
    if (value == nil || value == NSNull.null) return @"";
    return [[value description] stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

static NSString *CI360AppleFirstText(
    NSArray<NSDictionary<NSString *, id> *> *sources,
    NSArray<NSString *> *keys
) {
    for (NSDictionary<NSString *, id> *source in sources) {
        for (NSString *key in keys) {
            NSString *value = CI360AppleText(source, key);
            if (value.length > 0) return value;
        }
    }
    return @"";
}

static NSString *CI360AppleGatewayHost(NSString *value) {
    NSString *normalized = [value ?: @"" stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
    while ([normalized hasSuffix:@"/"]) {
        normalized = [normalized substringToIndex:normalized.length - 1];
    }
    NSRange suffix = [normalized rangeOfString:@"/t/mobile"
                                       options:(NSCaseInsensitiveSearch |
                                                NSBackwardsSearch)];
    if (suffix.location != NSNotFound && NSMaxRange(suffix) == normalized.length) {
        normalized = [normalized substringToIndex:suffix.location];
    }
    while ([normalized hasSuffix:@"/"]) {
        normalized = [normalized substringToIndex:normalized.length - 1];
    }
    return normalized;
}

/** The SDK alone receives the /t/mobile endpoint; runtime storage keeps its base URL. */
static NSString *CI360AppleMobileTagServer(NSString *value) {
    NSString *base = CI360AppleGatewayHost(value);
    return base.length > 0 ? [base stringByAppendingString:@"/t/mobile"] : @"";
}

static NSDictionary<NSString *, NSString *> *CI360AppleStringDictionary(id raw) {
    if (![raw isKindOfClass:NSDictionary.class]) return @{};
    NSMutableDictionary<NSString *, NSString *> *result =
        [NSMutableDictionary dictionary];
    [(NSDictionary *)raw enumerateKeysAndObjectsUsingBlock:
        ^(id key, id value, BOOL *stop) {
        if (key != nil && value != nil && value != NSNull.null) {
            result[[key description]] = [value description];
        }
    }];
    return result;
}

static NSString *CI360AppleJSONValueText(id value) {
    if (value == nil || value == NSNull.null) return @"";
    if ([value isKindOfClass:NSString.class]) return value;
    if ([NSJSONSerialization isValidJSONObject:value]) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:value
                                                       options:0
                                                         error:nil];
        if (data != nil) {
            return [[NSString alloc] initWithData:data
                                         encoding:NSUTF8StringEncoding] ?: @"";
        }
    }
    return [value description] ?: @"";
}

static NSString *CI360AppleJSONText(
    NSDictionary *primary,
    NSDictionary *fallback,
    NSArray<NSString *> *keys
) {
    for (NSDictionary *values in @[primary ?: @{}, fallback ?: @{}]) {
        for (NSString *key in keys) {
            id value = values[key];
            if (value != nil && value != NSNull.null) {
                return CI360AppleJSONValueText(value);
            }
        }
    }
    return @"";
}

static NSDictionary<NSString *, id> *CI360AppleContentMetadata(NSData *data) {
    NSMutableDictionary<NSString *, id> *values = [@{
        @"content": @"",
        @"taskId": @"",
        @"creativeId": @"",
        @"recGroup": @"",
        @"requestId": @"",
    } mutableCopy];
    if (data.length == 0) return values;
    id decoded = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (decoded == nil) {
        values[@"content"] = [[NSString alloc] initWithData:data
                                                   encoding:NSUTF8StringEncoding] ?: @"";
        return values;
    }
    NSDictionary *root = [decoded isKindOfClass:NSDictionary.class] ? decoded : nil;
    NSDictionary *spot = nil;
    if ([decoded isKindOfClass:NSArray.class]) {
        id first = [(NSArray *)decoded firstObject];
        if ([first isKindOfClass:NSDictionary.class]) spot = first;
    } else {
        spot = root;
    }
    NSArray *spots = [root[@"spots"] isKindOfClass:NSArray.class]
        ? root[@"spots"]
        : nil;
    if ([spots.firstObject isKindOfClass:NSDictionary.class]) {
        spot = spots.firstObject;
    }
    values[@"content"] = CI360AppleJSONText(spot, root, @[@"content"]);
    values[@"taskId"] = CI360AppleJSONText(
        spot, root, @[@"taskId", @"taskID", @"task_id"]
    );
    values[@"creativeId"] = CI360AppleJSONText(
        spot, root, @[@"creativeId", @"creativeID", @"creative_id"]
    );
    values[@"recGroup"] = CI360AppleJSONText(
        spot,
        root,
        @[@"recGroup", @"rec_group", @"channelType", @"channel_type"]
    );
    values[@"requestId"] = CI360AppleJSONText(
        spot, root, @[@"requestId", @"requestID", @"request_id"]
    );
    return values;
}

static NSString *CI360AppleContentType(NSHTTPURLResponse *response) {
    __block NSString *contentType = @"";
    [response.allHeaderFields enumerateKeysAndObjectsUsingBlock:
        ^(id key, id value, BOOL *stop) {
        if ([[key description] caseInsensitiveCompare:@"Content-Type"] ==
            NSOrderedSame) {
            contentType = [value description] ?: @"";
            *stop = YES;
        }
    }];
    return contentType;
}

static NSString *CI360AppleSessionBindingValue(NSUInteger index) {
    NSString *binding = [SASCollector getSessionBindingParamter];
    NSRange separator = [binding ?: @"" rangeOfString:@"="];
    if (separator.location == NSNotFound) return @"";
    NSArray<NSString *> *values = [
        [binding substringFromIndex:NSMaxRange(separator)]
        componentsSeparatedByString:@"*"
    ];
    return values.count > index ? values[index] : @"";
}

static NSData *CI360AppleDeviceToken(NSString *raw) {
    NSString *clean = [[raw ?: @"" stringByReplacingOccurrencesOfString:@" "
                                                              withString:@""]
        stringByReplacingOccurrencesOfString:@"-" withString:@""];
    if (clean.length > 0 && clean.length % 2 == 0) {
        NSMutableData *data = [NSMutableData dataWithCapacity:clean.length / 2];
        BOOL valid = YES;
        for (NSUInteger index = 0; index < clean.length; index += 2) {
            unsigned int byte = 0;
            NSString *pair = [clean substringWithRange:NSMakeRange(index, 2)];
            NSScanner *scanner = [NSScanner scannerWithString:pair];
            if (![scanner scanHexInt:&byte] || !scanner.isAtEnd) {
                valid = NO;
                break;
            }
            uint8_t value = (uint8_t)byte;
            [data appendBytes:&value length:1];
        }
        if (valid) return data;
    }
    return [[NSData alloc] initWithBase64EncodedString:raw ?: @"" options:0];
}

@interface CI360AppleCompletionGate : NSObject
@property(nonatomic, copy) CI360AppleOperationCompletion completion;
@property(nonatomic, copy, nullable) dispatch_block_t cancelHandler;
@property(nonatomic, copy, nullable) dispatch_block_t timeoutBlock;
@property(nonatomic) BOOL finished;
- (void)armTimeout;
- (void)setCancellationHandlerSafely:(dispatch_block_t _Nullable)handler;
- (void)succeed:(NSDictionary<NSString *, id> *)values
        outcome:(CI360AppleOutcome)outcome;
- (void)fail:(NSError *)error;
- (void)finish:(NSDictionary<NSString *, id> * _Nullable)result
          error:(NSError * _Nullable)error;
@end

@implementation CI360AppleCompletionGate
- (void)armTimeout {
    __weak typeof(self) weakSelf = self;
    dispatch_block_t timeout = dispatch_block_create(0, ^{
        CI360AppleCompletionGate *strongSelf = weakSelf;
        if (strongSelf == nil) return;
        __block dispatch_block_t cancelHandler;
        @synchronized (strongSelf) {
            if (strongSelf.finished) return;
            strongSelf.finished = YES;
            cancelHandler = strongSelf.cancelHandler;
            strongSelf.cancelHandler = nil;
            strongSelf.timeoutBlock = nil;
        }
        if (cancelHandler != nil) cancelHandler();
        NSError *error = CI360AppleError(
            @"operation_timeout",
            @"CI360 operation did not complete within 30 seconds.",
            @{}
        );
        dispatch_async(dispatch_get_main_queue(), ^{
            strongSelf.completion(nil, error);
        });
    });
    self.timeoutBlock = timeout;
    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30 * NSEC_PER_SEC)),
        dispatch_get_global_queue(QOS_CLASS_UTILITY, 0),
        timeout
    );
}
- (void)setCancellationHandlerSafely:(dispatch_block_t)handler {
    BOOL cancelImmediately = NO;
    @synchronized (self) {
        if (self.finished) cancelImmediately = handler != nil;
        else self.cancelHandler = handler;
    }
    if (cancelImmediately) handler();
}
- (void)succeed:(NSDictionary<NSString *, id> *)values
        outcome:(CI360AppleOutcome)outcome {
    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithDictionary:
        values ?: @{}];
    result[@"outcome"] = CI360AppleOutcomeValue(outcome);
    [self finish:result error:nil];
}
- (void)fail:(NSError *)error {
    [self finish:nil error:error];
}
- (void)finish:(NSDictionary<NSString *, id> *)result
          error:(NSError *)error {
    @synchronized (self) {
        if (self.finished) return;
        self.finished = YES;
        self.cancelHandler = nil;
    }
    if (self.timeoutBlock != nil) dispatch_block_cancel(self.timeoutBlock);
    self.timeoutBlock = nil;
    dispatch_async(dispatch_get_main_queue(), ^{
        self.completion(result, error);
    });
}
@end

@interface CI360AppleSpotHandler : NSObject <SpotDataHandlerWithIds>
@property(nonatomic, strong) CI360AppleCompletionGate *gate;
@property(nonatomic, copy) void (^finished)(CI360AppleSpotHandler *);
@end

@implementation CI360AppleSpotHandler
- (void)dataForSpotId:(NSString *)spotId
          withContent:(NSString *)content
               taskId:(NSString *)taskId
           creativeId:(NSString *)creativeId
          andRecGroup:(NSString *)recGroup {
    [self.gate succeed:@{
        @"content": content ?: @"",
        @"spotId": spotId ?: @"",
        @"taskId": taskId ?: @"",
        @"creativeId": creativeId ?: @"",
        @"recGroup": recGroup ?: @"",
        @"requestId": @"",
    } outcome:CI360AppleOutcomeCompleted];
    self.finished(self);
}
- (void)noDataForSpotId:(NSString *)spotId {
    [self.gate fail:CI360AppleError(
        @"no_spot_content",
        [NSString stringWithFormat:@"No content returned for spot '%@'.", spotId ?: @""],
        @{@"spotId": spotId ?: @""}
    )];
    self.finished(self);
}
- (void)failureForSpotId:(NSString *)spotId
           withErrorCode:(long)errorCode
         andErrorMessage:(NSString *)errorMessage {
    [self.gate fail:CI360AppleError(
        @"spot_content_failed",
        errorMessage ?: @"Spot data request failed.",
        @{@"spotId": spotId ?: @"", @"sdkErrorCode": @(errorCode)}
    )];
    self.finished(self);
}
@end

@interface CI360AppleExecutor () <CLLocationManagerDelegate>
@property(nonatomic, strong) id<CI360AppleRuntimeHost> runtimeHost;
@property(nonatomic, strong) CLLocationManager *locationManager;
@property(nonatomic, strong) NSMutableSet<CI360AppleSpotHandler *> *spotHandlers;
@property(nonatomic, strong) NSURLSession *session;
@property(nonatomic, strong, nullable) CI360AppleCompletionGate *locationPermissionGate;
@end

@implementation CI360AppleExecutor

- (instancetype)initWithRuntimeHost:(id<CI360AppleRuntimeHost>)runtimeHost {
    self = [super init];
    if (self) {
        NSParameterAssert(runtimeHost != nil);
        _runtimeHost = runtimeHost;
        _locationManager = [CLLocationManager new];
        _locationManager.delegate = self;
        _spotHandlers = [NSMutableSet set];
        NSURLSessionConfiguration *configuration =
            NSURLSessionConfiguration.ephemeralSessionConfiguration;
        configuration.timeoutIntervalForRequest = 20;
        configuration.timeoutIntervalForResource = 30;
        _session = [NSURLSession sessionWithConfiguration:configuration];
    }
    return self;
}

- (void)dealloc {
    [self.session invalidateAndCancel];
}

+ (NSSet<NSString *> *)supportedOperations {
    return CI360AppleSupportedOperations();
}

+ (BOOL)handleMobileMessage:(NSDictionary *)userInfo
                application:(UIApplication *)application {
    return [SASCollector handleMobileMessage:userInfo WithApplication:application];
}

- (void)executeOperation:(NSString *)operation
                 payload:(NSDictionary<NSString *, id> *)payload
              completion:(CI360AppleOperationCompletion)completion {
    CI360AppleCompletionGate *gate = [CI360AppleCompletionGate new];
    gate.completion = completion;
    CI360AppleAction action = CI360AppleActionForOperation(operation ?: @"");
    if (action == CI360AppleActionUnknown) {
        [gate fail:CI360AppleError(
            @"unknown_operation",
            [NSString stringWithFormat:@"Unknown canonical operation '%@'.", operation ?: @""],
            @{}
        )];
        return;
    }
    NSDictionary<NSString *, id> *inputs = payload ?: @{};
    NSString *validation = CI360AppleValidateInputs(action, inputs);
    if (validation != nil) {
        [gate fail:CI360AppleError(@"invalid_inputs", validation, @{})];
        return;
    }
    if (action == CI360AppleActionSdkSpotSignal) {
        BOOL hasTaskId = CI360AppleText(inputs, @"taskId").length > 0;
        BOOL hasCreativeId = CI360AppleText(inputs, @"creativeId").length > 0;
        BOOL hasExtendedId =
            CI360AppleText(inputs, @"recGroup").length > 0 ||
            CI360AppleText(inputs, @"requestId").length > 0;
        if (hasTaskId != hasCreativeId || (hasExtendedId && !hasTaskId)) {
            [gate fail:CI360AppleError(
                @"invalid_inputs",
                @"taskId and creativeId are required together; recGroup and requestId require both.",
                @{}
            )];
            return;
        }
    }
    [gate armTimeout];
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            [self dispatchAction:action inputs:inputs gate:gate];
        } @catch (NSException *exception) {
            [gate fail:CI360AppleError(
                @"platform_exception",
                exception.reason ?: @"Apple platform operation failed.",
                @{}
            )];
        }
    });
}

- (void)dispatchAction:(CI360AppleAction)action
                 inputs:(NSDictionary<NSString *, id> *)inputs
                   gate:(CI360AppleCompletionGate *)gate {
    switch (action) {
        case CI360AppleActionSdkInitialize:
            [self initializeWithInputs:inputs gate:gate];
            return;
        case CI360AppleActionSdkShutdown:
            [SASCollector shutdown];
            [self writeDisabledState:YES
                              values:@{@"disabled": @YES}
                             outcome:CI360AppleOutcomeInvoked
                                gate:gate];
            return;
        case CI360AppleActionSdkIdentityAttach: {
            NSString *value = CI360AppleText(inputs, @"identityValue");
            NSString *type = CI360AppleText(inputs, @"identityType");
            [SASCollector identity:value withType:type completion:^(BOOL success) {
                if (success) {
                    [gate succeed:@{@"success": @YES} outcome:CI360AppleOutcomeCompleted];
                } else {
                    [gate fail:CI360AppleError(
                        @"identity_rejected",
                        @"CI360 identity attachment was rejected.",
                        @{}
                    )];
                }
            }];
            return;
        }
        case CI360AppleActionSdkIdentityDetach:
            [self detachAndReinitialize:NO gate:gate];
            return;
        case CI360AppleActionSdkIdentityDetachAndReinitialize:
            [self detachAndReinitialize:YES gate:gate];
            return;
        case CI360AppleActionSdkSessionRestart:
            [SASCollector shutdown];
            [self initializeWithInputs:@{} gate:gate];
            return;
        case CI360AppleActionSdkDeviceIdReset:
            [SASCollector resetDeviceId];
            [gate succeed:@{@"success": @YES} outcome:CI360AppleOutcomeInvoked];
            return;
        case CI360AppleActionSdkDiagnosticsRead:
            [self readDiagnosticsWithGate:gate];
            return;
        case CI360AppleActionSdkEventSend:
            [SASCollector addAppEvent:CI360AppleText(inputs, @"eventName")
                                 data:CI360AppleStringDictionary(inputs[@"attributes"])];
            [gate succeed:@{@"accepted": @YES} outcome:CI360AppleOutcomeQueued];
            return;
        case CI360AppleActionSdkPageTrack:
            [SASCollector newPage:CI360AppleText(inputs, @"uri")];
            [gate succeed:@{} outcome:CI360AppleOutcomeInvoked];
            return;
        case CI360AppleActionSdkEventCartSend: {
            SASCollectorEvent *event = [[SASCollectorEvent alloc]
                initWithKey:CI360AppleText(inputs, @"eventName")
                 attributes:CI360AppleStringDictionary(inputs[@"attributes"])];
            [event addCartItem:CI360AppleStringDictionary(inputs[@"cartItem"])];
            [SASCollector addAppEvent:event];
            [gate succeed:@{@"accepted": @YES} outcome:CI360AppleOutcomeQueued];
            return;
        }
        case CI360AppleActionSdkContentLoad:
            [self loadContent:inputs gate:gate];
            return;
        case CI360AppleActionSdkContentPresent:
            [self runtimeEffect:CI360AppleRuntimeEffectPresentContent
                         inputs:inputs
                        outcome:CI360AppleOutcomeRequested
                           gate:gate];
            return;
        case CI360AppleActionSdkSpotSignal:
            [self signalSpot:inputs gate:gate];
            return;
        case CI360AppleActionSdkMessagingRegister:
            [self registerMessaging:inputs gate:gate];
            return;
        case CI360AppleActionDeviceLocationPermissions:
            [self locationPermissions:inputs gate:gate];
            return;
        case CI360AppleActionSdkLocationMonitor: {
            BOOL enabled = [inputs[@"enabled"] boolValue];
            enabled
                ? [SASCollector startMonitoringLocation]
                : [SASCollector disableLocationMonitoring];
            [gate succeed:@{@"enabled": @(enabled)}
                  outcome:CI360AppleOutcomeRequested];
            return;
        }
        case CI360AppleActionStorageTenantManage:
            [self runtimeEffect:CI360AppleRuntimeEffectStorageTenantManage
                         inputs:inputs
                        outcome:CI360AppleOutcomeCompleted
                           gate:gate];
            return;
        case CI360AppleActionStorageSpotDefinitionsManage:
            [self runtimeEffect:CI360AppleRuntimeEffectStorageSpotDefinitionsManage
                         inputs:inputs
                        outcome:CI360AppleOutcomeCompleted
                           gate:gate];
            return;
        case CI360AppleActionStorageDebugLogManage:
            [self runtimeEffect:CI360AppleRuntimeEffectStorageDebugLogManage
                         inputs:inputs
                        outcome:CI360AppleOutcomeCompleted
                           gate:gate];
            return;
        case CI360AppleActionStorageNotificationsManage:
            [self runtimeEffect:CI360AppleRuntimeEffectStorageNotificationsManage
                         inputs:inputs
                        outcome:CI360AppleOutcomeCompleted
                           gate:gate];
            return;
        case CI360AppleActionSseVisitorInitialize:
        case CI360AppleActionSseEventVisitorSend:
        case CI360AppleActionSseEventKnownUserSend:
        case CI360AppleActionSseIdentityAttach:
        case CI360AppleActionSseIdentityDetach:
        case CI360AppleActionSseContentFetch:
            [self executeServerAction:action inputs:inputs gate:gate];
            return;
        default:
            [gate fail:CI360AppleError(
                @"unsupported_action",
                @"No Apple implementation exists for this canonical operation.",
                @{}
            )];
    }
}

- (void)initializeWithInputs:(NSDictionary<NSString *, id> *)inputs
                        gate:(CI360AppleCompletionGate *)gate {
    NSDictionary<NSString *, id> *tenant =
        [inputs[@"tenant"] isKindOfClass:NSDictionary.class]
            ? inputs[@"tenant"]
            : @{};
    if (tenant.count == 0) {
        [self initializeActiveConfigurationWithValues:@{} gate:gate];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [self.runtimeHost
        executeRuntimeEffect:CI360AppleRuntimeEffectStorageTenantManage
                     payload:@{@"command": @"save", @"tenant": tenant}
                  completion:^(NSDictionary *result, NSError *error) {
        CI360AppleExecutor *strongSelf = weakSelf;
        if (strongSelf == nil) {
            [gate fail:CI360AppleError(
                @"executor_unavailable",
                @"Apple executor was released before tenant activation completed.",
                @{}
            )];
            return;
        }
        if (error != nil) {
            [gate fail:error];
            return;
        }
        [strongSelf initializeActiveConfigurationWithValues:result ?: @{} gate:gate];
    }];
}

- (void)initializeActiveConfigurationWithValues:
            (NSDictionary<NSString *, id> *)tenantState
                                          gate:(CI360AppleCompletionGate *)gate {
    __weak typeof(self) weakSelf = self;
    [self.runtimeHost executeRuntimeEffect:CI360AppleRuntimeEffectActiveConfiguration
                                  payload:@{}
                               completion:^(NSDictionary *configuration, NSError *error) {
        CI360AppleExecutor *strongSelf = weakSelf;
        if (strongSelf == nil) {
            [gate fail:CI360AppleError(
                @"executor_unavailable",
                @"Apple executor was released before initialization completed.",
                @{}
            )];
            return;
        }
        if (error != nil) {
            [gate fail:error];
            return;
        }
        NSString *tenantID = CI360AppleText(
            configuration ?: @{},
            @"tenantId"
        );
        if (tenantID.length == 0) {
            tenantID = CI360AppleText(configuration ?: @{}, @"externalTenantId");
        }
        NSString *appID = CI360AppleText(configuration ?: @{}, @"appId");
        NSString *tagServer = CI360AppleText(configuration ?: @{}, @"tagServer");
        if (tagServer.length == 0) {
            tagServer = CI360AppleText(configuration ?: @{}, @"gatewayHost");
        }
        if (tenantID.length == 0 || appID.length == 0 || tagServer.length == 0) {
            [gate fail:CI360AppleError(
                @"missing_active_configuration",
                @"No complete active tenant configuration is applied.",
                @{}
            )];
            return;
        }
        NSString *appVersion = CI360AppleText(configuration ?: @{}, @"appVersion");
        [SASCollector setApplicationVersion:
            appVersion.length > 0 ? appVersion : @"1.1.0"];
        [SASCollector setTenantId:tenantID];
        [SASCollector setAppId:appID];
        [SASCollector setTagServer:CI360AppleMobileTagServer(tagServer)];
        [SASCollector initializeCollection];
        NSMutableDictionary<NSString *, id> *values = [tenantState mutableCopy];
        values[@"success"] = @YES;
        [strongSelf writeDisabledState:NO
                                values:values
                               outcome:CI360AppleOutcomeInvoked
                                  gate:gate];
    }];
}

- (void)writeDisabledState:(BOOL)disabled
                    values:(NSDictionary<NSString *, id> *)values
                   outcome:(CI360AppleOutcome)outcome
                      gate:(CI360AppleCompletionGate *)gate {
    [self.runtimeHost
        executeRuntimeEffect:CI360AppleRuntimeEffectSdkDisabledStateWrite
                     payload:@{@"disabled": @(disabled)}
                  completion:^(NSDictionary *result, NSError *error) {
        if (error != nil) {
            [gate fail:error];
            return;
        }
        if (![result[@"disabled"] isKindOfClass:NSNumber.class] ||
            [result[@"disabled"] boolValue] != disabled) {
            [gate fail:CI360AppleError(
                @"invalid_disabled_state_result",
                @"Runtime host did not confirm the requested SDK disabled state.",
                @{@"disabled": @(disabled)}
            )];
            return;
        }
        [gate succeed:values outcome:outcome];
    }];
}

- (void)detachAndReinitialize:(BOOL)reinitialize
                         gate:(CI360AppleCompletionGate *)gate {
    void (^finished)(BOOL) = ^(BOOL success) {
        if (!success) {
            [gate fail:CI360AppleError(
                @"identity_detach_rejected",
                @"CI360 identity detachment was rejected.",
                @{}
            )];
            return;
        }
        if (reinitialize) {
            [self initializeWithInputs:@{} gate:gate];
        } else {
            [gate succeed:@{@"success": @YES} outcome:CI360AppleOutcomeCompleted];
        }
    };
    reinitialize
        ? [SASCollector shutdownAndDetachIdentity:finished]
        : [SASCollector detachIdentity:finished];
}

- (NSDictionary<NSString *, id> *)diagnostics {
    return @{
        @"appVersion": [SASCollector applicationVersion] ?: @"",
        @"tenantId": [SASCollector tenantId] ?: @"",
        @"tagServer": [SASCollector tagServer] ?: @"",
        @"deviceId": [SASCollector deviceId] ?: @"",
        @"ci360Id": CI360AppleSessionBindingValue(0),
        @"sessionId": CI360AppleSessionBindingValue(1),
        @"loadId": CI360AppleSessionBindingValue(2),
    };
}

- (void)readDiagnosticsWithGate:(CI360AppleCompletionGate *)gate {
    NSDictionary<NSString *, id> *sdkValues = [self diagnostics];
    [self.runtimeHost
        executeRuntimeEffect:CI360AppleRuntimeEffectActiveConfiguration
                     payload:@{}
                  completion:^(NSDictionary *configuration, NSError *error) {
        if (error != nil) {
            [gate fail:error];
            return;
        }
        NSDictionary<NSString *, id> *active = configuration ?: @{};
        NSMutableDictionary<NSString *, id> *values =
            [sdkValues mutableCopy];
        values[@"gatewayHost"] = CI360AppleGatewayHost(CI360AppleFirstText(
            @[active, sdkValues],
            @[@"gatewayHost", @"tagServer"]
        ));
        values[@"externalTenant"] = CI360AppleFirstText(
            @[active, sdkValues],
            @[@"externalTenant", @"externalTenantId", @"tenantId"]
        );
        values[@"appId"] = CI360AppleText(active, @"appId");
        [gate succeed:values outcome:CI360AppleOutcomeCompleted];
    }];
}

- (void)loadContent:(NSDictionary<NSString *, id> *)inputs
                gate:(CI360AppleCompletionGate *)gate {
    CI360AppleSpotHandler *handler = [CI360AppleSpotHandler new];
    handler.gate = gate;
    __weak typeof(self) weakSelf = self;
    handler.finished = ^(CI360AppleSpotHandler *completed) {
        @synchronized (weakSelf.spotHandlers) {
            [weakSelf.spotHandlers removeObject:completed];
        }
    };
    @synchronized (self.spotHandlers) {
        [self.spotHandlers addObject:handler];
    }
    __weak CI360AppleSpotHandler *weakHandler = handler;
    [gate setCancellationHandlerSafely:^{
        CI360AppleSpotHandler *timedOutHandler = weakHandler;
        if (timedOutHandler == nil) return;
        @synchronized (weakSelf.spotHandlers) {
            [weakSelf.spotHandlers removeObject:timedOutHandler];
        }
    }];
    NSDictionary *attributes = CI360AppleStringDictionary(inputs[@"attributes"]);
    NSString *spotID = CI360AppleText(inputs, @"spotId");
    attributes.count > 0
        ? [SASCollector loadSpotData:spotID
                     withAttributes:attributes
              withCompletionHandler:handler]
        : [SASCollector loadSpotData:spotID withCompletionHandler:handler];
}

- (void)signalSpot:(NSDictionary<NSString *, id> *)inputs
              gate:(CI360AppleCompletionGate *)gate {
    NSString *signal = CI360AppleText(inputs, @"signal").lowercaseString;
    NSString *spotID = CI360AppleText(inputs, @"spotId");
    NSString *taskID = CI360AppleText(inputs, @"taskId");
    NSString *creativeID = CI360AppleText(inputs, @"creativeId");
    NSString *recGroup = CI360AppleText(inputs, @"recGroup");
    NSString *requestID = CI360AppleText(inputs, @"requestId");
    if ([signal isEqualToString:@"click"]) {
        if (requestID.length > 0) {
            [SASCollector registerSpotClickWith:spotID
                                         taskId:taskID
                                     creativeId:creativeID
                                   andRequestId:requestID];
        } else if (recGroup.length > 0) {
            [SASCollector registerSpotClickWith:spotID
                                         taskId:taskID
                                     creativeId:creativeID
                                    andRecGroup:recGroup];
        } else if (taskID.length > 0) {
            [SASCollector registerSpotClickWith:spotID
                                         taskId:taskID
                                  andCreativeId:creativeID];
        } else {
            [SASCollector registerSpotClickWith:spotID];
        }
    } else if ([signal isEqualToString:@"viewable"]) {
        if (requestID.length > 0) {
            [SASCollector registerSpotViewableWith:spotID
                                             taskId:taskID
                                         creativeId:creativeID
                                       andRequestId:requestID];
        } else if (recGroup.length > 0) {
            [SASCollector registerSpotViewableWith:spotID
                                             taskId:taskID
                                         creativeId:creativeID
                                        andRecGroup:recGroup];
        } else if (taskID.length > 0) {
            [SASCollector registerSpotViewableWith:spotID
                                             taskId:taskID
                                      andCreativeId:creativeID];
        } else {
            [SASCollector registerSpotViewableWith:spotID];
        }
    } else {
        [gate fail:CI360AppleError(
            @"invalid_spot_signal",
            [NSString stringWithFormat:@"Unsupported spot signal '%@'.", signal],
            @{}
        )];
        return;
    }
    [gate succeed:@{} outcome:CI360AppleOutcomeQueued];
}

- (void)registerMessaging:(NSDictionary<NSString *, id> *)inputs
                     gate:(CI360AppleCompletionGate *)gate {
    NSData *token = CI360AppleDeviceToken(CI360AppleText(inputs, @"deviceToken"));
    if (token == nil || token.length == 0) {
        [gate fail:CI360AppleError(
            @"invalid_device_token",
            @"Device token must be hexadecimal or base64.",
            @{}
        )];
        return;
    }
    [SASCollector registerForMobileMessages:token
                          completionHandler:^{
        [gate succeed:@{@"registered": @YES} outcome:CI360AppleOutcomeCompleted];
    } failureHandler:^{
        [gate fail:CI360AppleError(
            @"messaging_registration_rejected",
            @"CI360 rejected the mobile message token.",
            @{}
        )];
    }];
}

- (void)locationPermissions:(NSDictionary<NSString *, id> *)inputs
                       gate:(CI360AppleCompletionGate *)gate {
    BOOL request = [inputs[@"request"] boolValue];
    if (request &&
        self.locationManager.authorizationStatus ==
            kCLAuthorizationStatusNotDetermined) {
        @synchronized (self) {
            if (self.locationPermissionGate != nil) {
                [gate fail:CI360AppleError(
                    @"location_permission_request_in_progress",
                    @"A location permission request is already in progress.",
                    @{}
                )];
                return;
            }
            self.locationPermissionGate = gate;
        }
        __weak typeof(self) weakSelf = self;
        __weak CI360AppleCompletionGate *weakGate = gate;
        [gate setCancellationHandlerSafely:^{
            @synchronized (weakSelf) {
                if (weakSelf.locationPermissionGate == weakGate) {
                    weakSelf.locationPermissionGate = nil;
                }
            }
        }];
        [self.locationManager requestWhenInUseAuthorization];
        return;
    }
    [self completeLocationPermissionsGate:gate requested:request];
}

- (void)completeLocationPermissionsGate:(CI360AppleCompletionGate *)gate
                               requested:(BOOL)requested {
    CLAuthorizationStatus status = self.locationManager.authorizationStatus;
    NSString *foreground;
    switch (status) {
        case kCLAuthorizationStatusAuthorizedAlways:
        case kCLAuthorizationStatusAuthorizedWhenInUse:
            foreground = @"granted";
            break;
        case kCLAuthorizationStatusDenied:
            foreground = @"denied";
            break;
        case kCLAuthorizationStatusRestricted:
            foreground = @"restricted";
            break;
        default:
            foreground = @"not determined";
            break;
    }
    [gate succeed:@{
        @"fineLocation": foreground,
        @"coarseLocation": foreground,
        @"background":
            status == kCLAuthorizationStatusAuthorizedAlways
                ? @"granted"
                : @"not granted",
        @"requestPending": @(requested),
    } outcome:requested ? CI360AppleOutcomeRequested : CI360AppleOutcomeCompleted];
}

- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager {
    [self completePendingLocationPermissionIfReady];
}

- (void)locationManager:(CLLocationManager *)manager
    didChangeAuthorizationStatus:(CLAuthorizationStatus)status {
    [self completePendingLocationPermissionIfReady];
}

- (void)completePendingLocationPermissionIfReady {
    if (self.locationManager.authorizationStatus ==
        kCLAuthorizationStatusNotDetermined) return;
    CI360AppleCompletionGate *gate;
    @synchronized (self) {
        gate = self.locationPermissionGate;
        self.locationPermissionGate = nil;
    }
    if (gate != nil) {
        [gate setCancellationHandlerSafely:nil];
        [self completeLocationPermissionsGate:gate requested:YES];
    }
}

- (void)runtimeEffect:(NSString *)effect
                inputs:(NSDictionary<NSString *, id> *)inputs
               outcome:(CI360AppleOutcome)outcome
                  gate:(CI360AppleCompletionGate *)gate {
    [self.runtimeHost executeRuntimeEffect:effect
                                   payload:inputs
                                completion:^(NSDictionary *result, NSError *error) {
        if (error != nil) [gate fail:error];
        else [gate succeed:result ?: @{} outcome:outcome];
    }];
}

- (void)executeServerAction:(CI360AppleAction)action
                      inputs:(NSDictionary<NSString *, id> *)inputs
                        gate:(CI360AppleCompletionGate *)gate {
    NSError *requestError;
    NSMutableURLRequest *request = [self serverRequestForAction:action
                                                         inputs:inputs
                                                          error:&requestError];
    if (request == nil) {
        [gate fail:requestError];
        return;
    }
    NSURLSessionDataTask *task = [self.session
        dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error != nil) {
            [gate fail:CI360AppleError(
                @"server_transport_failed",
                error.localizedDescription,
                @{}
            )];
            return;
        }
        if (![response isKindOfClass:NSHTTPURLResponse.class]) {
            [gate fail:CI360AppleError(
                @"invalid_server_response",
                @"CI360 server response was not HTTP.",
                @{}
            )];
            return;
        }
        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        NSString *body = [[NSString alloc] initWithData:data ?: NSData.data
                                               encoding:NSUTF8StringEncoding] ?: @"";
        NSMutableDictionary<NSString *, id> *values = [@{
            @"status": @(http.statusCode),
            @"contentType": CI360AppleContentType(http),
            @"body": body,
        } mutableCopy];
        if (action == CI360AppleActionSseContentFetch) {
            [values addEntriesFromDictionary:CI360AppleContentMetadata(data)];
        }
        if (action == CI360AppleActionSseVisitorInitialize && body.length > 0) {
            id decoded = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if ([decoded isKindOfClass:NSDictionary.class]) {
                id visitorID = decoded[@"visitorId"];
                if (visitorID == nil && [decoded[@"data"] isKindOfClass:NSDictionary.class]) {
                    visitorID = decoded[@"data"][@"visitorId"];
                }
                values[@"visitorId"] = visitorID ?: @"";
            }
        }
        if (http.statusCode < 200 || http.statusCode >= 300) {
            [gate fail:CI360AppleError(
                @"server_http_failed",
                [NSString stringWithFormat:@"CI360 server returned HTTP %ld.",
                    (long)http.statusCode],
                values
            )];
            return;
        }
        [gate succeed:values outcome:CI360AppleOutcomeCompleted];
    }];
    __weak NSURLSessionDataTask *weakTask = task;
    [gate setCancellationHandlerSafely:^{
        [weakTask cancel];
    }];
    [task resume];
}

- (NSMutableURLRequest *)serverRequestForAction:(CI360AppleAction)action
                                         inputs:(NSDictionary<NSString *, id> *)inputs
                                          error:(NSError **)error {
    NSString *gateway = CI360AppleText(inputs, @"gatewayHost");
    NSString *tenant = CI360AppleText(inputs, @"externalTenantId");
    NSString *token = CI360AppleText(inputs, @"bearerToken");
    NSURLComponents *components = [NSURLComponents componentsWithString:gateway];
    if (components == nil ||
        !([components.scheme.lowercaseString isEqualToString:@"http"] ||
          [components.scheme.lowercaseString isEqualToString:@"https"]) ||
        components.host.length == 0) {
        if (error) *error = CI360AppleError(
            @"invalid_gateway",
            @"External Gateway Host must be an HTTP(S) URL.",
            @{}
        );
        return nil;
    }
    NSString *base = [gateway stringByTrimmingCharactersInSet:
        [NSCharacterSet characterSetWithCharactersInString:@"/"]];
    NSString *method = @"GET";
    NSString *path;
    NSData *body;
    NSString *contentType;
    switch (action) {
        case CI360AppleActionSseVisitorInitialize:
            path = [NSString stringWithFormat:@"/t/events/i/%@",
                [self segment:tenant]];
            break;
        case CI360AppleActionSseEventVisitorSend:
            method = @"POST";
            path = [NSString stringWithFormat:@"/t/events/e/%@/%@",
                [self segment:tenant],
                [self segment:CI360AppleText(inputs, @"visitorId")]];
            body = [self eventBody:inputs[@"events"] error:error];
            contentType = @"application/x-ndjson";
            break;
        case CI360AppleActionSseEventKnownUserSend:
            method = @"POST";
            path = [NSString stringWithFormat:
                @"/t/events/e/%@/id_type=%@/id_value=%@",
                [self segment:tenant],
                [self segment:CI360AppleText(inputs, @"identityType")],
                [self segment:CI360AppleText(inputs, @"identityValue")]];
            body = [self eventBody:inputs[@"events"] error:error];
            contentType = @"application/x-ndjson";
            break;
        case CI360AppleActionSseIdentityAttach:
            method = @"POST";
            path = [NSString stringWithFormat:
                @"/t/events/d/%@/%@/id_type=%@/id_value=%@",
                [self segment:tenant],
                [self segment:CI360AppleText(inputs, @"visitorId")],
                [self segment:CI360AppleText(inputs, @"identityType")],
                [self segment:CI360AppleText(inputs, @"identityValue")]];
            body = [@"{}" dataUsingEncoding:NSUTF8StringEncoding];
            contentType = @"application/json";
            break;
        case CI360AppleActionSseIdentityDetach:
            method = @"DELETE";
            path = [NSString stringWithFormat:@"/t/events/d/%@/%@",
                [self segment:tenant],
                [self segment:CI360AppleText(inputs, @"visitorId")]];
            break;
        case CI360AppleActionSseContentFetch:
            path = [NSString stringWithFormat:
                @"/t/content/%@/id_type=%@/id_value=%@/spotkey=%@",
                [self segment:tenant],
                [self segment:CI360AppleText(inputs, @"identityType")],
                [self segment:CI360AppleText(inputs, @"identityValue")],
                [self segment:CI360AppleText(inputs, @"spotId")]];
            break;
        default:
            if (error) *error = CI360AppleError(
                @"unsupported_server_action",
                @"Unsupported CI360 server operation.",
                @{}
            );
            return nil;
    }
    if (body == nil && (action == CI360AppleActionSseEventVisitorSend ||
                        action == CI360AppleActionSseEventKnownUserSend)) {
        return nil;
    }
    NSMutableURLRequest *request = [
        NSMutableURLRequest alloc
    ];
    request = [request initWithURL:[NSURL URLWithString:
        [base stringByAppendingString:path]]];
    request.HTTPMethod = method;
    request.timeoutInterval = 20;
    request.HTTPBody = body;
    [request setValue:[@"Bearer " stringByAppendingString:token]
   forHTTPHeaderField:@"Authorization"];
    [request setValue:
        action == CI360AppleActionSseContentFetch
            ? @"application/json, text/html, */*"
            : @"application/json"
   forHTTPHeaderField:@"Accept"];
    if (contentType != nil) {
        [request setValue:contentType forHTTPHeaderField:@"Content-Type"];
    }
    return request;
}

- (NSData *)eventBody:(id)raw error:(NSError **)error {
    NSArray *events = [raw isKindOfClass:NSArray.class] ? raw : nil;
    if (events.count == 0 || events.count > 15) {
        if (error) *error = CI360AppleError(
            @"invalid_events",
            @"Events must contain between 1 and 15 JSON objects.",
            @{}
        );
        return nil;
    }
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (id event in events) {
        if (![event isKindOfClass:NSDictionary.class] ||
            ![NSJSONSerialization isValidJSONObject:event]) {
            if (error) *error = CI360AppleError(
                @"invalid_events",
                @"Every event must be a JSON object.",
                @{}
            );
            return nil;
        }
        NSData *data = [NSJSONSerialization dataWithJSONObject:event options:0 error:error];
        if (data == nil) return nil;
        [lines addObject:[[NSString alloc] initWithData:data
                                              encoding:NSUTF8StringEncoding]];
    }
    return [[lines componentsJoinedByString:@"\n"]
        dataUsingEncoding:NSUTF8StringEncoding];
}

- (NSString *)segment:(NSString *)value {
    NSMutableCharacterSet *allowed = [NSMutableCharacterSet alphanumericCharacterSet];
    [allowed addCharactersInString:@"-._~"];
    return [value stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
}

@end
