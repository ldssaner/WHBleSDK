//
//  WHHeartRateCalculator.h
//  WHBleSDK
//
//  心率计算器
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol WHHeartRateListener <NSObject>

/// 计算出心率
/// @param bpm 心率值 (beats per minute)
- (void)didCalculateHeartRate:(int)bpm;

@end

@interface WHHeartRateCalculator : NSObject

/// 心率监听器
@property (nonatomic, weak, nullable) id<WHHeartRateListener> listener;

/// 输入信号点
/// @param point 信号值
- (void)inputPoint:(float)point;

/// 重置计算器
- (void)reset;

@end

NS_ASSUME_NONNULL_END

