//
//  WHDataUtils.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHDataUtils.h"

static int _atomicInteger = 1;
static int const kMaxSequenceNumber = 100;

@implementation WHDataUtils

+ (uint8_t)getIncrementNumber {
    @synchronized(self) {
        int num = _atomicInteger++;
        if (num >= kMaxSequenceNumber) {
            _atomicInteger = 1;
        }
        return [self intToByte:num];
    }
}

+ (uint8_t)intToByte:(int)value {
    return (uint8_t)(value & 0xFF);
}

+ (int)byteArrayToInt:(NSData *)data {
    const uint8_t *bytes = [data bytes];
    return ((bytes[0] & 0xFF) << 16) | ((bytes[1] & 0xFF) << 8) | (bytes[2] & 0xFF);
}

+ (int)byteArrayToInt4:(NSData *)data {
    if ([data length] != 4) {
        return 0;
    }
    const uint8_t *bytes = [data bytes];
    return ((bytes[0] & 0xFF) << 24) | ((bytes[1] & 0xFF) << 16) | ((bytes[2] & 0xFF) << 8) | (bytes[3] & 0xFF);
}

+ (int)byteArrayToInt1:(NSData *)data {
    if (data.length < 1) {
        return 0;
    }
    uint8_t byte = 0;
    [data getBytes:&byte length:1];
    return (int)byte;
}

+ (NSData *)intToByteArray:(int)value {
    uint8_t result[3];
    result[2] = (uint8_t)((value >> 16) & 0xFF);
    result[1] = (uint8_t)((value >> 8) & 0xFF);
    result[0] = (uint8_t)(value & 0xFF);
    return [NSData dataWithBytes:result length:3];
}

+ (int)extractAccelerationWithLowByte:(uint8_t)lowByte highByte:(uint8_t)highByte {
    // 合并高低字节为 16-bit
    int value = ((highByte & 0xFF) << 8) | (lowByte & 0xFF);
    // 右移 3 位，去掉低 3 位（只保留高 13 位）
    value = value >> 3;
    // 进行符号扩展（如果最高位是 1，则补全负数）
    if ((value & 0x1000) != 0) {
        value |= ~0x1FFF;
    }
    return value;
}

+ (double)convertToG:(int)rawValue {
    return (rawValue * 16.0) / pow(2, 12);  // 4096 = 2^(13-1) 表示 ±16g
}

+ (double)convertToMillivolts16:(int)adcValue {
    // 16位 ADC 转换为毫伏
    // 参考电压 2.4V, 增益 6, 分辨率 16位
    double refVoltage = 2.4;
    double gain = 6.0;
    double resolution = 65536.0;  // 2^16
    return (adcValue * refVoltage) / (gain * resolution) * 1000.0;
}

+ (double)convertToMillivolts24:(int)adcValue gain:(int)gain {
    // 24位 ADC 转换为毫伏
    // 参考电压 2.4V
    double refVoltage = 2.4;
    double resolution = 16777216.0;  // 2^24
    return (adcValue * refVoltage) / (gain * resolution) * 1000.0;
}

+ (NSString *)dataToHexString:(NSData *)data {
    if (!data || [data length] == 0) {
        return @"";
    }
    NSMutableString *string = [[NSMutableString alloc] initWithCapacity:[data length] * 2];
    
    [data enumerateByteRangesUsingBlock:^(const void *bytes, NSRange byteRange, BOOL *stop) {
        unsigned char *dataBytes = (unsigned char *)bytes;
        for (NSInteger i = 0; i < byteRange.length; i++) {
            NSString *hexStr = [NSString stringWithFormat:@"%02x", dataBytes[i]];
            [string appendString:hexStr];
        }
    }];
    
    return string;
}

@end

