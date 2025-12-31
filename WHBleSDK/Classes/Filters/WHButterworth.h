//
//  WHButterworth.h
//  WHBleSDK
//
//  Butterworth 滤波器
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHButterworth : NSObject

/// 设置低通滤波器
/// @param order 阶数
/// @param sampleRate 采样率
/// @param cutoffFrequency 截止频率
- (void)lowPassWithOrder:(int)order sampleRate:(double)sampleRate cutoffFrequency:(double)cutoffFrequency;

/// 设置高通滤波器
/// @param order 阶数
/// @param sampleRate 采样率
/// @param cutoffFrequency 截止频率
- (void)highPassWithOrder:(int)order sampleRate:(double)sampleRate cutoffFrequency:(double)cutoffFrequency;

/// 设置带通滤波器
/// @param order 阶数
/// @param sampleRate 采样率
/// @param centerFrequency 中心频率
/// @param widthFrequency 带宽
- (void)bandPassWithOrder:(int)order sampleRate:(double)sampleRate centerFrequency:(double)centerFrequency widthFrequency:(double)widthFrequency;

/// 设置带阻滤波器
/// @param order 阶数
/// @param sampleRate 采样率
/// @param centerFrequency 中心频率
/// @param widthFrequency 带宽
- (void)bandStopWithOrder:(int)order sampleRate:(double)sampleRate centerFrequency:(double)centerFrequency widthFrequency:(double)widthFrequency;

/// 滤波
/// @param input 输入值
/// @return 滤波后的值
- (double)filter:(double)input;

/// 重置滤波器
- (void)reset;

@end

NS_ASSUME_NONNULL_END

