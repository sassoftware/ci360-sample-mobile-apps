#import <CoreLocation/CoreLocation.h>
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import "GeneratedCI360AppleOperations.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSErrorDomain const CI360AppleExecutorErrorDomain;

FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectActiveConfiguration;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectStorageTenantManage;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectStorageSpotDefinitionsManage;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectStorageDebugLogManage;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectStorageNotificationsManage;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectPresentContent;
FOUNDATION_EXPORT NSString * const CI360AppleRuntimeEffectSdkDisabledStateWrite;

typedef void (^CI360AppleOperationCompletion)(
    NSDictionary<NSString *, id> * _Nullable result,
    NSError * _Nullable error
);

@protocol CI360AppleRuntimeHost <NSObject>
- (void)executeRuntimeEffect:(NSString *)effect
                     payload:(NSDictionary<NSString *, id> *)payload
                  completion:(CI360AppleOperationCompletion)completion;
@end

/// One Apple implementation of the canonical CI360 operation contract.
///
/// Native Swift, React Native iOS and Flutter iOS compile this exact source.
/// Runtime hosts own only active configuration, app-local stores and creative
/// presentation; SDK, device, validation, composition and server behavior live here.
@interface CI360AppleExecutor : NSObject

- (instancetype)initWithRuntimeHost:(id<CI360AppleRuntimeHost>)runtimeHost
    NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)executeOperation:(NSString *)operation
                 payload:(NSDictionary<NSString *, id> *)payload
              completion:(CI360AppleOperationCompletion)completion
    NS_SWIFT_NAME(execute(operation:payload:completion:));

+ (NSSet<NSString *> *)supportedOperations;
+ (BOOL)handleMobileMessage:(NSDictionary *)userInfo
                application:(UIApplication *)application;

@end

NS_ASSUME_NONNULL_END
