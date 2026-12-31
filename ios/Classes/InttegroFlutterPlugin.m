#import "InttegroFlutterPlugin.h"

#import <Inttegro/Inttegro-Swift.h>

static NSString *const InttegroChannelName = @"com.inttegro/sdk";
static NSString *const InttegroEventChannelName = @"com.inttegro/sdk/events";
static NSString *const InttegroTelemetryChannelName = @"com.inttegro/sdk/telemetry";
static UIViewController *_Nullable InttegroTopViewController(
  UIViewController *_Nullable controller
);

@interface InttegroFlutterStreamHandler : NSObject <FlutterStreamHandler>
@property(nonatomic, copy, nullable) FlutterEventSink sink;
@end

@implementation InttegroFlutterStreamHandler

- (FlutterError *)onListenWithArguments:(id)arguments
                              eventSink:(FlutterEventSink)events
{
  self.sink = [events copy];
  return nil;
}

- (FlutterError *)onCancelWithArguments:(id)arguments
{
  self.sink = nil;
  return nil;
}

@end

@implementation InttegroFlutterPlugin {
  InttegroPaymentSheetCoordinator *_coordinator;
  __weak NSObject<FlutterPluginRegistrar> *_registrar;
  InttegroFlutterStreamHandler *_eventHandler;
  InttegroFlutterStreamHandler *_telemetryHandler;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar
{
  FlutterMethodChannel *channel = [FlutterMethodChannel
    methodChannelWithName:InttegroChannelName
          binaryMessenger:registrar.messenger];
  InttegroFlutterPlugin *instance = [[InttegroFlutterPlugin alloc]
    initWithRegistrar:registrar];
  [registrar addMethodCallDelegate:instance channel:channel];
  [registrar addApplicationDelegate:instance];
  FlutterEventChannel *eventChannel = [FlutterEventChannel
    eventChannelWithName:InttegroEventChannelName
         binaryMessenger:registrar.messenger];
  [eventChannel setStreamHandler:instance->_eventHandler];
  FlutterEventChannel *telemetryChannel = [FlutterEventChannel
    eventChannelWithName:InttegroTelemetryChannelName
         binaryMessenger:registrar.messenger];
  [telemetryChannel setStreamHandler:instance->_telemetryHandler];
}

- (instancetype)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar
{
  self = [super init];
  if (self) {
    _coordinator = [[InttegroPaymentSheetCoordinator alloc] init];
    _registrar = registrar;
    _eventHandler = [[InttegroFlutterStreamHandler alloc] init];
    _telemetryHandler = [[InttegroFlutterStreamHandler alloc] init];
    __weak InttegroFlutterPlugin *weakSelf = self;
    [_coordinator setLifecycleEventHandler:^(NSDictionary *event) {
      dispatch_async(dispatch_get_main_queue(), ^{
        InttegroFlutterPlugin *strongSelf = weakSelf;
        if (strongSelf != nil && strongSelf->_eventHandler.sink != nil) {
          strongSelf->_eventHandler.sink(event);
        }
      });
    }];
    [_coordinator setTelemetryEventHandler:^(NSDictionary *event) {
      dispatch_async(dispatch_get_main_queue(), ^{
        InttegroFlutterPlugin *strongSelf = weakSelf;
        if (strongSelf != nil && strongSelf->_telemetryHandler.sink != nil) {
          strongSelf->_telemetryHandler.sink(event);
        }
      });
    }];
  }
  return self;
}

- (BOOL)application:(UIApplication *)application
            openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options
{
  return [InttegroPaymentSheetCoordinator handleStripeReturn:url];
}

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result
{
  if ([call.method isEqualToString:@"initializePaymentSheet"]) {
    if (![call.arguments isKindOfClass:[NSDictionary class]]) {
      result([FlutterError
        errorWithCode:@"invalid_configuration"
               message:@"The payment sheet configuration must be an object."
               details:nil]);
      return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      [self->_coordinator
        initializePaymentSheet:(NSDictionary *)call.arguments
        completion:^(NSString *code, NSString *message) {
          if (code != nil) {
            result([FlutterError errorWithCode:code message:message details:nil]);
            return;
          }
          result(nil);
        }];
    });
    return;
  }

  if ([call.method isEqualToString:@"presentPaymentSheet"]) {
    dispatch_async(dispatch_get_main_queue(), ^{
      // An implicit engine can register plugins before its view controller attaches.
      UIViewController *presenter = InttegroTopViewController(self->_registrar.viewController);
      if (presenter.viewIfLoaded.window == nil) {
        result([FlutterError
          errorWithCode:@"presentation_unavailable"
                 message:@"The payment sheet needs an active Flutter screen."
                 details:nil]);
        return;
      }
      [self->_coordinator
        presentPaymentSheetFrom:presenter
        completion:^(NSDictionary *payload, NSString *code, NSString *message) {
          if (code != nil) {
            result([FlutterError errorWithCode:code message:message details:nil]);
            return;
          }
          result(payload);
        }];
    });
    return;
  }

  result(FlutterMethodNotImplemented);
}

static UIViewController *InttegroTopViewController(UIViewController *controller)
{
  if (controller == nil) {
    return nil;
  }
  if (controller.presentedViewController != nil) {
    return InttegroTopViewController(controller.presentedViewController);
  }
  if ([controller isKindOfClass:[UINavigationController class]]) {
    return InttegroTopViewController(
      ((UINavigationController *)controller).visibleViewController
    );
  }
  if ([controller isKindOfClass:[UITabBarController class]]) {
    return InttegroTopViewController(
      ((UITabBarController *)controller).selectedViewController
    );
  }
  return controller;
}

@end
