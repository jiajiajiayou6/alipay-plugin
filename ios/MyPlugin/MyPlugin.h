//
//  MyPlugin.h
//  支付宝 APP 支付插件（iOS）@20261204
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface MyPlugin : WeAppNativePlugin

// 缓存 JS 回调，支付完成后（含从支付宝 App 唤回）回传结果
@property (nonatomic, copy, nullable) WeAppNativePluginCallback payCallback;

@end

NS_ASSUME_NONNULL_END
