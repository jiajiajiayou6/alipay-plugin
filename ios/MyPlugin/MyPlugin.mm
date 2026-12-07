//
//  MyPlugin.mm
//  支付宝 APP 支付插件（iOS）@20261204
//
//  前端调用：wx.miniapp.loadNativePlugin({pluginId}) -> plugin.aliPay({orderInfo}, callback)
//  原理：服务端下单返回 orderInfo -> AlipaySDK payOrder 拉起支付宝 App
//  回调：支付结果通过 callback 回传 JS；App 被支付宝唤回时走 openURL -> processOrderWithPaymentResult
//
//  注意：WEAPP_DEFINE_PLUGIN_ID / WEAPP_EXPORT_PLUGIN_METHOD_ASYNC 两个宏展开后是
//  Obj-C 方法实现，必须放在 @implementation 内部（2026-12-07 云编译修正）
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "WeAppNativePlugin.framework/WeAppNativePlugin.h"
#import "MyPlugin.h"
#import <AlipaySDK/AlipaySDK.h>

// 与插件工程、app.js、支付宝开放平台登记的 URL Scheme 保持一致
static NSString * const kAliPayScheme = @"swdzxalipay";

// 插件实例化（constructor 在动态库加载时自动执行）
__attribute__((constructor))
static void initPluginConstructor() {
    [MyPlugin registerPluginAndInit:[[MyPlugin alloc] init]];
}

@implementation MyPlugin

// 注册插件 ID（工具生成的真实 pluginId）
WEAPP_DEFINE_PLUGIN_ID(wxd81b46767e6e3c41)

// 注册插件异步方法：aliPay({orderInfo}, callback)
WEAPP_EXPORT_PLUGIN_METHOD_ASYNC(aliPay, @selector(aliPay:withCallback:))

// 插件初始化方法，在注册插件后会被自动调用
- (void)initPlugin {
    NSLog(@"[AliPayPlugin] initPlugin");
    // 注册 AppDelegate 回调：支付宝 App 支付完成后通过 URL Scheme 唤回本 App
    [self registerAppDelegateMethod:@selector(application:openURL:options:)];
}

#pragma mark - 暴露给 JS 的异步方法：aliPay({orderInfo}, callback)

- (void)aliPay:(NSDictionary *)param withCallback:(WeAppNativePluginCallback)callback {
    NSString *orderInfo = [param objectForKey:@"orderInfo"] ?: @"";
    NSLog(@"[AliPayPlugin] aliPay called, orderInfo len=%lu", (unsigned long)orderInfo.length);
    if (orderInfo.length == 0) {
        callback(@{@"resultStatus": @"4000", @"memo": @"orderInfo为空"});
        return;
    }
    // 缓存回调，供从支付宝 App 唤回时回传结果
    self.payCallback = callback;
    [[AlipaySDK defaultService] payOrder:orderInfo
                              fromScheme:kAliPayScheme
                                callback:^(NSDictionary *resultDic) {
        // 未安装支付宝 App 时走 H5 收银台，结果在此回调
        NSLog(@"[AliPayPlugin] payOrder callback: %@", resultDic);
        if (self.payCallback) {
            self.payCallback(resultDic);
            self.payCallback = nil;
        }
    }];
}

#pragma mark - 支付宝 App 唤回处理

// 从支付宝 App 跳回时会调用；App 被系统杀死后重开也会走这里
- (void)application:(UIApplication *)app
            openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
    NSLog(@"[AliPayPlugin] openURL: %@", url);
    [[AlipaySDK defaultService] processOrderWithPaymentResult:url
                                               standbyCallback:^(NSDictionary *resultDic) {
        NSLog(@"[AliPayPlugin] standbyCallback: %@", resultDic);
        if (self.payCallback) {
            self.payCallback(resultDic);
            self.payCallback = nil;
        } else {
            // 回调已释放（如 App 重启），改用事件通知 JS
            [self sendMiniPluginEvent:resultDic];
        }
    }];
}

@end
