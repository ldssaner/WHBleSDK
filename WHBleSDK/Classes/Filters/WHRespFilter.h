//
//  WHRespFilter.h
//  WHBleSDK
//
//  呼吸信号滤波器
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHRespFilter : NSObject

/// 批量滤波
/// @param inputSignal 输入信号
/// @return 滤波后的信号
- (NSArray<NSNumber *> *)filterRespBatch:(NSArray<NSNumber *> *)inputSignal;

/// 重置滤波器
- (void)reset;

@end

NS_ASSUME_NONNULL_END

