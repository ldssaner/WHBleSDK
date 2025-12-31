//
//  WHBleDataParser.h
//  WHBleSDK
//
//  蓝牙数据解析器 - 解析 ECG 和设备数据
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "WHBleDevice.h"

@class WHGravityModel;

NS_ASSUME_NONNULL_BEGIN

@interface WHBleDataParser : NSObject

/// 当前监测模式
@property (nonatomic, assign) int currentMode;

#pragma mark - 回调
/// ECG 数据回调
@property (nonatomic, copy, nullable) WHEcgDataBlock onEcgData;

/// ECG 滤波数据回调
@property (nonatomic, copy, nullable) WHEcgFilteredDataBlock onEcgFilteredData;

/// 通知数据回调
@property (nonatomic, copy, nullable) WHNotifyDataBlock onNotifyData;

/// 设备信息回调
@property (nonatomic, copy, nullable) WHDeviceInfoBlock onDeviceInfo;

/// 导联脱落状态回调
@property (nonatomic, copy, nullable) void (^onLeadOffStatus)(NSString *status);

#pragma mark - 解析方法
/// 解析 ECG 数据
/// @param data 原始数据
/// @param mode 监测模式
- (void)parseEcgData:(NSData *)data mode:(WHMonitorMode)mode;

/// 解析写入响应
/// @param data 响应数据
- (void)parseWriteResponse:(NSData *)data;

/// 解析电量数据
/// @param data 电量数据
- (void)parsePowerData:(NSData *)data;

/// 重置解析器状态
- (void)reset;

@end

NS_ASSUME_NONNULL_END

