//
//  WHNotchFilter50.h
//  WHBleSDK
//
//  陷波滤波器 (50Hz)
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHNotchFilter50 : NSObject

/// 初始化陷波滤波器
/// @param sampleRate 采样率
- (instancetype)initWithSampleRate:(int)sampleRate;

/// 应用滤波器
/// @param inputSignal 输入信号
/// @return 滤波后的信号
- (NSArray<NSNumber *> *)applyFilter:(NSArray<NSNumber *> *)inputSignal;

/// 重置滤波器
- (void)reset;

@end

NS_ASSUME_NONNULL_END

