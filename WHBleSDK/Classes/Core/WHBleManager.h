//
//  WHBleManager.h
//  WHBleSDK
//
//  蓝牙管理器 - 负责扫描、连接、断开等操作
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>

@class WHBleDevice;
@protocol WHBleManagerDelegate;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - 断开连接类型
typedef NS_ENUM(NSInteger, WHBleDisconnectType) {
    WHBleDisconnectTypeNone = 0,        // 未断开
    WHBleDisconnectTypeManual,          // 手动断开
    WHBleDisconnectTypeUnbind,          // 解绑设备
    WHBleDisconnectTypeTimeout,         // 超时断开
    WHBleDisconnectTypeLogout,          // 退出登录
    WHBleDisconnectTypeDeviceError,     // 设备异常
    WHBleDisconnectTypeBluetoothOff,    // 系统蓝牙关闭
};

#pragma mark - 蓝牙状态
typedef NS_ENUM(NSInteger, WHBleState) {
    WHBleStateUnknown = 0,              // 未知状态
    WHBleStateResetting,                // 重置中
    WHBleStateUnsupported,              // 不支持蓝牙
    WHBleStateUnauthorized,             // 未授权
    WHBleStatePoweredOff,               // 蓝牙已关闭
    WHBleStatePoweredOn,                // 蓝牙已开启
};

#pragma mark - Block 定义
typedef void (^WHPeripheralListUpdateBlock)(NSArray<WHBleDevice *> *deviceList);
typedef void (^WHConnectionResultBlock)(WHBleDevice * _Nullable device, NSError * _Nullable error);
typedef void (^WHDisconnectionBlock)(WHBleDevice *device, WHBleDisconnectType type, NSError * _Nullable error);

#pragma mark - WHBleManager
@interface WHBleManager : NSObject

/// 单例实例
+ (instancetype)sharedManager;

/// 代理
@property (nonatomic, weak, nullable) id<WHBleManagerDelegate> delegate;

/// 当前蓝牙状态
@property (nonatomic, assign, readonly) WHBleState bleState;

/// 当前连接的设备
@property (nonatomic, strong, readonly, nullable) WHBleDevice *connectedDevice;

/// 扫描到的设备列表
@property (nonatomic, strong, readonly) NSArray<WHBleDevice *> *discoveredDevices;

/// 是否正在扫描
@property (nonatomic, assign, readonly) BOOL isScanning;

/// 蓝牙是否已授权
@property (nonatomic, assign, readonly) BOOL isBluetoothAuthorized;

#pragma mark - 扫描相关

/// 开始扫描设备
/// @param timeout 扫描超时时间（秒），0 表示不超时
- (void)startScanWithTimeout:(NSTimeInterval)timeout;

/// 停止扫描
- (void)stopScan;

#pragma mark - 连接相关

/// 通过设备 identifier 连接设备
/// @param identifier 设备 UUID 字符串
/// @param completion 连接结果回调
- (void)connectWithIdentifier:(NSString *)identifier
                   completion:(nullable WHConnectionResultBlock)completion;

/// 连接指定设备
/// @param device 设备对象
/// @param completion 连接结果回调
- (void)connectDevice:(WHBleDevice *)device
           completion:(nullable WHConnectionResultBlock)completion;

/// 断开当前连接
/// @param type 断开类型
- (void)disconnectWithType:(WHBleDisconnectType)type;

/// 断开指定设备连接
/// @param device 设备对象
/// @param type 断开类型
- (void)disconnectDevice:(WHBleDevice *)device
                    type:(WHBleDisconnectType)type;

#pragma mark - Block 回调设置

/// 设备列表更新回调
@property (nonatomic, copy, nullable) WHPeripheralListUpdateBlock onDeviceListUpdate;

/// 连接结果回调
@property (nonatomic, copy, nullable) WHConnectionResultBlock onConnectionResult;

/// 断开连接回调
@property (nonatomic, copy, nullable) WHDisconnectionBlock onDisconnection;

@end

#pragma mark - WHBleManagerDelegate
@protocol WHBleManagerDelegate <NSObject>

@optional

/// 蓝牙状态变化
/// @param manager 管理器
/// @param state 新状态
- (void)bleManager:(WHBleManager *)manager didUpdateState:(WHBleState)state;

/// 发现新设备
/// @param manager 管理器
/// @param device 设备
/// @param RSSI 信号强度
- (void)bleManager:(WHBleManager *)manager didDiscoverDevice:(WHBleDevice *)device RSSI:(NSNumber *)RSSI;

/// 设备列表更新
/// @param manager 管理器
/// @param devices 设备列表
- (void)bleManager:(WHBleManager *)manager didUpdateDeviceList:(NSArray<WHBleDevice *> *)devices;

/// 设备连接成功
/// @param manager 管理器
/// @param device 设备
- (void)bleManager:(WHBleManager *)manager didConnectDevice:(WHBleDevice *)device;

/// 设备连接失败
/// @param manager 管理器
/// @param device 设备
/// @param error 错误信息
- (void)bleManager:(WHBleManager *)manager didFailToConnectDevice:(WHBleDevice *)device error:(NSError *)error;

/// 设备断开连接
/// @param manager 管理器
/// @param device 设备
/// @param type 断开类型
/// @param error 错误信息
- (void)bleManager:(WHBleManager *)manager didDisconnectDevice:(WHBleDevice *)device type:(WHBleDisconnectType)type error:(nullable NSError *)error;

/// 扫描超时
/// @param manager 管理器
- (void)bleManagerDidScanTimeout:(WHBleManager *)manager;

@end

NS_ASSUME_NONNULL_END

