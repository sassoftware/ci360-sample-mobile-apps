#import "MobileSdkFlutterPlugin.h"
#import "CI360AppleExecutor.h"
#import <SASCollector/SASCollector.h>
#import "./views/InlineAdViewFactory.h"
#import "./views/InterstitialAdViewFactory.h"

@interface CI360FlutterAppleRuntimeHost : NSObject <CI360AppleRuntimeHost>
@property(nonatomic, weak) FlutterMethodChannel *channel;
@property(nonatomic, strong) NSMutableDictionary<NSString *, id> *pending;
- (instancetype)initWithChannel:(FlutterMethodChannel *)channel;
- (void)invalidate;
@end

@implementation CI360FlutterAppleRuntimeHost
- (instancetype)initWithChannel:(FlutterMethodChannel *)channel {
  self = [super init];
  if (self) {
    _channel = channel;
    _pending = [NSMutableDictionary dictionary];
  }
  return self;
}

- (void)executeRuntimeEffect:(NSString *)effect
                     payload:(NSDictionary<NSString *, id> *)payload
                  completion:(CI360AppleOperationCompletion)completion {
  NSString *requestId = NSUUID.UUID.UUIDString;
  @synchronized (self.pending) {
    self.pending[requestId] = [completion copy];
  }
  FlutterMethodChannel *channel = self.channel;
  if (channel == nil) {
    [self completeRequest:requestId
                   result:nil
                    error:@"Flutter runtime host is not connected."
                     code:@"runtime_host_missing"];
    return;
  }
  __weak typeof(self) weakSelf = self;
  [channel invokeMethod:@"CI360RuntimeHostRequest"
              arguments:@{
                @"requestId": requestId,
                @"effect": effect,
                @"inputs": payload ?: @{},
              }
                 result:^(id response) {
    if ([response isKindOfClass:[FlutterError class]]) {
      FlutterError *flutterError = response;
      [weakSelf completeRequest:requestId
                        result:nil
                         error:flutterError.message ?: @"Flutter runtime host failed."
                          code:flutterError.code ?: @"runtime_host_failed"];
    } else if (response == FlutterMethodNotImplemented) {
      [weakSelf completeRequest:requestId
                        result:nil
                         error:@"Flutter runtime host is not registered."
                          code:@"runtime_host_missing"];
    } else {
      [weakSelf completeRequest:requestId
                        result:[response isKindOfClass:[NSDictionary class]]
                          ? response
                          : @{}
                         error:nil
                          code:nil];
    }
  }];
  dispatch_after(
    dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30 * NSEC_PER_SEC)),
    dispatch_get_main_queue(),
    ^{
      [weakSelf completeRequest:requestId
                        result:nil
                         error:@"Flutter runtime host timed out."
                          code:@"runtime_host_timeout"];
    }
  );
}

- (void)completeRequest:(NSString *)requestId
                 result:(NSDictionary *)result
                  error:(NSString *)message
                   code:(NSString *)code {
  CI360AppleOperationCompletion completion;
  @synchronized (self.pending) {
    completion = self.pending[requestId];
    [self.pending removeObjectForKey:requestId];
  }
  if (completion == nil) return;
  if (message.length > 0) {
    completion(nil, [NSError
      errorWithDomain:CI360AppleExecutorErrorDomain
                 code:3
             userInfo:@{
               NSLocalizedDescriptionKey: message,
               @"code": code ?: @"runtime_host_failed",
             }]);
  } else {
    completion(result ?: @{}, nil);
  }
}

- (void)invalidate {
  NSDictionary<NSString *, id> *pending;
  @synchronized (self.pending) {
    pending = [self.pending copy];
    [self.pending removeAllObjects];
  }
  NSError *error = [NSError
    errorWithDomain:CI360AppleExecutorErrorDomain
               code:4
           userInfo:@{
             NSLocalizedDescriptionKey: @"Flutter runtime host was invalidated.",
             @"code": @"runtime_host_invalidated",
           }];
  for (id value in pending.allValues) {
    CI360AppleOperationCompletion completion = value;
    completion(nil, error);
  }
}
@end

@interface CI360FlutterSimpleSpotHandler : NSObject <SpotDataHandler>
@property(nonatomic, copy) FlutterResult result;
@property(nonatomic, copy) void (^finished)(id handler);
@end

@implementation CI360FlutterSimpleSpotHandler
- (void)dataForSpotId:(NSString *)spotId withContent:(NSString *)content {
  self.result(content ?: @"");
  self.finished(self);
}
- (void)noDataForSpotId:(NSString *)spotId {
  self.result(@"");
  self.finished(self);
}
- (void)failureForSpotId:(NSString *)spotId
           withErrorCode:(long)errorCode
         andErrorMessage:(NSString *)errorMessage {
  self.result([FlutterError
    errorWithCode:@"loadSpotData"
    message:errorMessage ?: @"Spot data request failed."
    details:@{@"spotId": spotId ?: @"", @"errorCode": @(errorCode)}]);
  self.finished(self);
}
@end

@interface CI360FlutterSpotHandlerWithIds : NSObject <SpotDataHandlerWithIds>
@property(nonatomic, copy) FlutterResult result;
@property(nonatomic, copy) void (^finished)(id handler);
@end

@implementation CI360FlutterSpotHandlerWithIds
- (void)dataForSpotId:(NSString *)spotId
          withContent:(NSString *)content
               taskId:(NSString *)taskId
           creativeId:(NSString *)creativeId
          andRecGroup:(NSString *)recGroup {
  self.result(@{
    @"spotId": spotId ?: @"",
    @"content": content ?: @"",
    @"taskId": taskId ?: @"",
    @"creativeId": creativeId ?: @"",
    @"recGroup": recGroup ?: @"",
    @"requestId": @""
  });
  self.finished(self);
}
- (void)noDataForSpotId:(NSString *)spotId {
  self.result(@{
    @"spotId": spotId ?: @"",
    @"content": @"",
    @"taskId": @"",
    @"creativeId": @"",
    @"recGroup": @"",
    @"requestId": @""
  });
  self.finished(self);
}
- (void)failureForSpotId:(NSString *)spotId
           withErrorCode:(long)errorCode
         andErrorMessage:(NSString *)errorMessage {
  self.result([FlutterError
    errorWithCode:@"loadSpotDataWithIds"
    message:errorMessage ?: @"Spot data request failed."
    details:@{@"spotId": spotId ?: @"", @"errorCode": @(errorCode)}]);
  self.finished(self);
}
@end

@interface MobileSdkFlutterPlugin ()
  @property(nonatomic, retain) FlutterMethodChannel *channel;
  @property(nonatomic, retain) NSMutableSet *activeSpotHandlers;
  @property(nonatomic, retain) CI360AppleExecutor *canonicalExecutor;
  @property(nonatomic, retain) CI360FlutterAppleRuntimeHost *canonicalRuntimeHost;
@end

@implementation MobileSdkFlutterPlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  // No bundled SASCollector.plist -- setDeveloperInitialized keeps the SDK from
  // auto-initializing before Dart-side setters run, matching the equivalent native iOS sample app.
  [SASCollector setDeveloperInitialized];
  InlineAdViewFactory* factory = [[InlineAdViewFactory alloc] initWithMessager:registrar.messenger];
  [registrar registerViewFactory:factory withId:@"inlineAdView"];
  InterstitialAdViewFactory *interstitialFactory = [[InterstitialAdViewFactory alloc] initWithMessager:registrar.messenger];
  [registrar registerViewFactory:interstitialFactory withId:@"interstitialAdView"];
  FlutterMethodChannel* channel = [FlutterMethodChannel
      methodChannelWithName:@"mobile_sdk_flutter"
            binaryMessenger:registrar.messenger];
  MobileSdkFlutterPlugin* instance = [[MobileSdkFlutterPlugin alloc] init];
  instance.activeSpotHandlers = [NSMutableSet set];
  instance.channel = channel;
  instance.canonicalRuntimeHost =
      [[CI360FlutterAppleRuntimeHost alloc] initWithChannel:channel];
  instance.canonicalExecutor = [[CI360AppleExecutor alloc]
      initWithRuntimeHost:instance.canonicalRuntimeHost];
  [registrar addMethodCallDelegate:instance channel:channel];
  [registrar addApplicationDelegate:instance];
}

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
  if ([call.method isEqualToString:@"executeOperation"]) {
    NSString *operation = call.arguments[@"operation"];
    NSDictionary *inputs = call.arguments[@"inputs"];
    [self.canonicalExecutor executeOperation:operation ?: @""
                                     payload:inputs ?: @{}
                                  completion:^(NSDictionary *values, NSError *error) {
      if (error != nil) {
        result([FlutterError
          errorWithCode:error.userInfo[@"code"] ?: @"ci360_operation_failed"
          message:error.localizedDescription
          details:error.userInfo]);
      } else {
        result(values ?: @{});
      }
    }];
  }
  else if ([call.method isEqualToString:@"getPlatformVersion"]) {
    result([@"iOS " stringByAppendingString:[[UIDevice currentDevice] systemVersion]]);
  }
  // LEGACY_COMPATIBILITY_TRANSPORT: the public Dart compatibility methods
  // delegate overlapping behavior to executeOperation. The branches below
  // remain only for old binaries and irreducible application lifecycle hooks.
  else if ([call.method isEqualToString:@"newPage"]) {
    [SASCollector newPage:call.arguments[@"uri"]];
    result(nil);
    }
  else if ([call.method isEqualToString:@"addAppEvent"]){
      NSString *eventKey = (NSString *)call.arguments[@"eventKey"];
      NSDictionary *data = call.arguments[@"data"];
      if (data != nil && ![data isKindOfClass:[NSNull class]]) {
        for(NSString* key in [data allKeys]) {
          [SASLogger info:[data objectForKey: key]];
        }
      }
      if ([data isKindOfClass:[NSNull class]]) {
          [SASCollector addAppEvent:eventKey data: nil];
      } else {
          [SASCollector addAppEvent:eventKey data: data];
      }
      result(nil);
  }
  else if ([call.method isEqualToString:@"sendCartEvent"]) {
      NSString *eventKey = call.arguments[@"eventKey"];
      NSDictionary *attributes = call.arguments[@"attributes"];
      NSDictionary *cartItem = call.arguments[@"cartItem"];
      SASCollectorEvent *event =
          [[SASCollectorEvent alloc] initWithKey:eventKey attributes:attributes];
      [event addCartItem:cartItem];
      [SASCollector addAppEvent:event];
      result(nil);
  }
  else if ([call.method isEqualToString:@"identity"]) {
    NSString *value = call.arguments[@"value"];
    NSString *type = call.arguments[@"type"];
    NSLog(@"value: %@, type: %@", value, type);

    [SASCollector identity:value withType:type completion:^(BOOL success){
      if (success) {
        NSLog(@"identity check success");
      } else {
        NSLog(@"identity check failure");
      }
       dispatch_async(dispatch_get_main_queue(), ^{
            result([NSNumber numberWithBool:success]);
       });
    }];
  }
  else if ([call.method isEqualToString:@"detachIdentity"]) {
    [SASCollector detachIdentity:^(BOOL success){
      if (success) {
        NSLog(@"detachIdentity success");
      } else {
        NSLog(@"detachIdentity failure");
      }
      dispatch_async(dispatch_get_main_queue(), ^{
        result([NSNumber numberWithBool:success]);
      });
    }];
  }
  else if ([call.method isEqualToString:@"registerForMobileMessages"]) {
      NSString* tokenString = call.arguments[@"token"];
      NSData* tokenData = [self hexStrToData:tokenString];
      [SASCollector registerForMobileMessages:tokenData completionHandler:^{
          SLogInfo(@"registerForMobileMessages  is successful.");
      } failureHandler:^{
          SLogError(@"registerForMobileMessages failed.");
      }];
      result(nil);
  }
  else if ([call.method isEqualToString:@"handleMobileMessage"]) {
    NSDictionary* msgData = call.arguments[@"data"];
      BOOL success = [SASCollector handleMobileMessage:msgData WithApplication:UIApplication.sharedApplication];
    result([NSNumber numberWithBool:success]);
  }
  else if ([call.method isEqualToString:@"startMonitoringLocation"]) {
    [SASCollector startMonitoringLocation];
    result(nil);
  }
  else if ([call.method isEqualToString:@"disableLocationMonitoring"]) {
    [SASCollector disableLocationMonitoring];
    result(nil);
  }
  else if ([call.method isEqualToString:@"shutdown"]) {
    [SASCollector shutdown];
    result(nil);
  }
  else if([call.method isEqualToString:@"getSessionBindingParameter"]) {
    result([SASCollector getSessionBindingParamter]);
  }
  else if([call.method isEqualToString:@"isEnabled"]) {
    NSString* tenantId = [SASCollector tenantId];
    result([NSNumber numberWithBool:(tenantId != nil && tenantId.length > 0)]);
  }
   else if([call.method isEqualToString:@"resetDeviceId"]) {
    [SASCollector resetDeviceId];
    result(nil);
  }
  else if([call.method isEqualToString:@"getDeviceId"]) {
    result([SASCollector deviceId]);
  }
  else if([call.method isEqualToString:@"getCi360Id"]) {
    result([self firstSessionBindingValue]);
  }
  else if([call.method isEqualToString:@"setCi360Id"]) {
    result(nil);
  }
  else if([call.method isEqualToString:@"getTenantId"]) {
    result([SASCollector tenantId]);
  }
  else if([call.method isEqualToString:@"getSessionId"]) {
    result([self sessionBindingValueAtIndex:1]);
  }
  else if([call.method isEqualToString:@"getLoadId"]) {
    result([self sessionBindingValueAtIndex:2]);
  }
  else if([call.method isEqualToString:@"setTenantId"]) {
    NSString* tenantId = call.arguments[@"tenantId"];
    [SASCollector setTenantId:tenantId];
    result(nil);
  }
  else if([call.method isEqualToString:@"getTagServer"]) {
    result([SASCollector tagServer]);
  }
  else if([call.method isEqualToString:@"setTagServer"]) {
    NSString* tagServer = call.arguments[@"tagServer"];
    [SASCollector setTagServer:tagServer];
    result(nil);
  }
  else if([call.method isEqualToString:@"getApplicationVersion"]) {
    result([SASCollector applicationVersion]);
  }
  else if([call.method isEqualToString:@"setApplicationVersion"]) {
    NSString* newVersion = call.arguments[@"appVersion"];
    [SASCollector setApplicationVersion:newVersion];
    result(nil);
  }
  else if([call.method isEqualToString:@"setTenant"]) {
      NSString *tenantId = call.arguments[@"tenantId"];
      NSString *tagServer = call.arguments[@"tagServer"];
      NSString *appId = call.arguments[@"appId"];
      [SASCollector setTenantId:tenantId];
      [SASCollector setTagServer:tagServer];
      [SASCollector setAppId:appId];
      [SASCollector initializeCollection];
      result([NSNumber numberWithBool:YES]);
  }
  else if([call.method isEqualToString:@"loadSpotData"]) {
      NSString *spotId = call.arguments[@"spotId"];
      NSDictionary *attributes = call.arguments[@"attrs"];
      CI360FlutterSimpleSpotHandler *handler = [CI360FlutterSimpleSpotHandler new];
      handler.result = result;
      __weak typeof(self) weakSelf = self;
      handler.finished = ^(id completed) {
          [weakSelf.activeSpotHandlers removeObject:completed];
      };
      [self.activeSpotHandlers addObject:handler];
      if (attributes != nil && ![attributes isKindOfClass:[NSNull class]] && attributes.count > 0) {
          [SASCollector loadSpotData:spotId
                      withAttributes:attributes
               withCompletionHandler:handler];
      } else {
          [SASCollector loadSpotData:spotId withCompletionHandler:handler];
      }
  }
  else if([call.method isEqualToString:@"loadSpotDataWithIds"]) {
      NSString *spotId = call.arguments[@"spotId"];
      NSDictionary *attributes = call.arguments[@"attrs"];
      CI360FlutterSpotHandlerWithIds *handler = [CI360FlutterSpotHandlerWithIds new];
      handler.result = result;
      __weak typeof(self) weakSelf = self;
      handler.finished = ^(id completed) {
          [weakSelf.activeSpotHandlers removeObject:completed];
      };
      [self.activeSpotHandlers addObject:handler];
      if (attributes != nil && ![attributes isKindOfClass:[NSNull class]] && attributes.count > 0) {
          [SASCollector loadSpotData:spotId
                      withAttributes:attributes
               withCompletionHandler:handler];
      } else {
          [SASCollector loadSpotData:spotId withCompletionHandler:handler];
      }
  }
  else if([call.method isEqualToString:@"registerSpotViewable"]) {
      [SASCollector registerSpotViewableWith:call.arguments[@"spotId"]];
      result(nil);
  }
  else if([call.method isEqualToString:@"registerSpotClicked"]) {
      [SASCollector registerSpotClickWith:call.arguments[@"spotId"]];
      result(nil);
  }
  else if([call.method isEqualToString:@"registerSpotViewableWithIds"]) {
      NSString *recGroup = call.arguments[@"recGroup"];
      if (recGroup.length > 0) {
          [SASCollector registerSpotViewableWith:call.arguments[@"spotId"]
                                          taskId:call.arguments[@"taskId"]
                                      creativeId:call.arguments[@"creativeId"]
                                    andRecGroup:recGroup];
      } else {
          [SASCollector registerSpotViewableWith:call.arguments[@"spotId"]
                                          taskId:call.arguments[@"taskId"]
                                   andCreativeId:call.arguments[@"creativeId"]];
      }
      result(nil);
  }
  else if([call.method isEqualToString:@"registerSpotViewableWithRequestId"]) {
      [SASCollector registerSpotViewableWith:call.arguments[@"spotKey"]
                                      taskId:call.arguments[@"taskId"]
                                  creativeId:call.arguments[@"creativeId"]
                               andRequestId:call.arguments[@"requestId"]];
      result(nil);
  }
  else if([call.method isEqualToString:@"registerSpotClickedWithIds"]) {
      NSString *recGroup = call.arguments[@"recGroup"];
      if (recGroup.length > 0) {
          [SASCollector registerSpotClickWith:call.arguments[@"spotId"]
                                       taskId:call.arguments[@"taskId"]
                                   creativeId:call.arguments[@"creativeId"]
                                 andRecGroup:recGroup];
      } else {
          [SASCollector registerSpotClickWith:call.arguments[@"spotId"]
                                       taskId:call.arguments[@"taskId"]
                                andCreativeId:call.arguments[@"creativeId"]];
      }
      result(nil);
  }
  else if([call.method isEqualToString:@"registerSpotClickedWithRequestId"]) {
      [SASCollector registerSpotClickWith:call.arguments[@"spotKey"]
                                   taskId:call.arguments[@"taskId"]
                               creativeId:call.arguments[@"creativeId"]
                            andRequestId:call.arguments[@"requestId"]];
      result(nil);
  }
  else {
    result(FlutterMethodNotImplemented);
  }
}

- (void)detachFromEngineForRegistrar:
    (NSObject<FlutterPluginRegistrar> *)registrar {
  [self.canonicalRuntimeHost invalidate];
  self.channel = nil;
}

-(NSString*)firstSessionBindingValue {
    return [self sessionBindingValueAtIndex:0];
}

-(NSString*)sessionBindingValueAtIndex:(NSUInteger)index {
    NSString *binding = [SASCollector getSessionBindingParamter];
    if (binding == nil || binding.length == 0) {
        return @"";
    }
    NSArray *parts = [binding componentsSeparatedByString:@"="];
    if (parts.count < 2) {
        return @"";
    }
    NSArray *values = [parts[1] componentsSeparatedByString:@"*"];
    if (values.count <= index) {
        return @"";
    }
    return values[index];
}

-(NSData*)hexStrToData:(NSString*)hexStr {
    NSString *cleanedHex = [hexStr stringByReplacingOccurrencesOfString:@" " withString:@""];
    NSMutableData *data = [[NSMutableData alloc] init];
    unsigned char wholeByte;
    char byteChars[3] = {'\0', '\0', '\0'};
    int i;
    for(i=0; i<[cleanedHex length] / 2; i++) {
        byteChars[0] = [cleanedHex characterAtIndex:i*2];
        byteChars[1] = [cleanedHex characterAtIndex:i*2+1];
        wholeByte = strtol(byteChars, NULL, 16);
        [data appendBytes:&wholeByte length:1];
    }
    return data;
}

@end
