//
//  WHResample.h
//  WHBleSDK
//
//  信号重采样
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHResample : NSObject

/// 对信号进行重采样
/// @param signal 输入信号
/// @param oldFs 原采样率
/// @param newFs 新采样率
/// @return 重采样后的信号
+ (NSArray<NSNumber *> *)signalWithSignal:(NSArray<NSNumber *> *)signal oldFs:(int)oldFs newFs:(int)newFs;

@end

NS_ASSUME_NONNULL_END

