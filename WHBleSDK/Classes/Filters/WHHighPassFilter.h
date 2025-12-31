//
//  WHHighPassFilter.h
//  WHBleSDK
//
//  高通滤波器
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHHighPassFilter : NSObject

/// 初始化高通滤波器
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

