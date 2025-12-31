//
//  WHCRC8Utils.h
//  WHBleSDK
//
//  CRC8 校验工具类
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHCRC8Utils : NSObject

/// 计算 CRC8 校验值
/// @param data 数据指针
/// @param length 数据长度
/// @return CRC8 校验值
+ (uint8_t)calculateCRC8:(uint8_t *)data length:(NSUInteger)length;

@end

NS_ASSUME_NONNULL_END

