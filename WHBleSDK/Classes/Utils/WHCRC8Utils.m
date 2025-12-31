//
//  WHCRC8Utils.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHCRC8Utils.h"

@implementation WHCRC8Utils

+ (uint8_t)calculateCRC8:(uint8_t *)data length:(NSUInteger)length {
    uint8_t crc = 0x00;  // 初始值
    uint8_t polynomial = 0x07;  // 多项式值

    for (NSUInteger i = 0; i < length; i++) {
        crc ^= data[i];  // XOR
        for (uint8_t j = 0; j < 8; j++) {
            if (crc & 0x80) {
                crc = (crc << 1) ^ polynomial;
            } else {
                crc <<= 1;
            }
        }
    }

    return crc;
}

@end

