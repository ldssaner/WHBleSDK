//
//  WHBleDevice+Internal.h
//  WHBleSDK
//
//  设备内部接口 - 仅供 SDK 内部使用
//  Copyright © 2025. All rights reserved.
//

#import "WHBleDevice.h"

NS_ASSUME_NONNULL_BEGIN

@interface WHBleDevice ()

/// 初始化方法 (内部使用)
/// @param peripheral 蓝牙外设
- (instancetype)initWithPeripheral:(CBPeripheral *)peripheral;

/// 获取内部 peripheral
- (CBPeripheral *)peripheral;

/// 处理连接成功
- (void)handleConnectionSuccess;

/// 处理断开连接
- (void)handleDisconnection;

@end

NS_ASSUME_NONNULL_END

