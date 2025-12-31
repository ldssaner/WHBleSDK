//
//  WHDataUtils.h
//  WHBleSDK
//
//  数据转换工具类
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface WHDataUtils : NSObject

/// 获取递增序列号
+ (uint8_t)getIncrementNumber;

/// 整数转字节
/// @param value 整数值
+ (uint8_t)intToByte:(int)value;

/// 3字节数组转整数 (大端序)
/// @param data 数据
+ (int)byteArrayToInt:(NSData *)data;

/// 4字节数组转整数 (大端序)
/// @param data 数据
+ (int)byteArrayToInt4:(NSData *)data;

/// 1字节数组转整数
/// @param data 数据
+ (int)byteArrayToInt1:(NSData *)data;

/// 整数转3字节数组
/// @param value 整数值
+ (NSData *)intToByteArray:(int)value;

/// 提取加速度值
/// @param lowByte 低字节
/// @param highByte 高字节
+ (int)extractAccelerationWithLowByte:(uint8_t)lowByte highByte:(uint8_t)highByte;

/// 原始值转 G 值
/// @param rawValue 原始值
+ (double)convertToG:(int)rawValue;

/// ADC 值转毫伏值 (16位)
/// @param adcValue ADC 原始值
+ (double)convertToMillivolts16:(int)adcValue;

/// ADC 值转毫伏值 (24位)
/// @param adcValue ADC 原始值
/// @param gain 增益
+ (double)convertToMillivolts24:(int)adcValue gain:(int)gain;

/// Data 转十六进制字符串
/// @param data 数据
+ (NSString *)dataToHexString:(NSData *)data;

@end

NS_ASSUME_NONNULL_END

