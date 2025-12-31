//
//  WHBleDevice.h
//  WHBleSDK
//
//  蓝牙设备类 - 封装设备信息和操作
//  Copyright © 2025. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>

@class WHGravityModel;
@protocol WHBleDeviceDelegate;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - 数据类型枚举
typedef NS_ENUM(NSInteger, WHNotifyDataType) {
    WHNotifyDataTypeNone = 0,
    WHNotifyDataTypeHeartRate,          // 心率
    WHNotifyDataTypeStepCount,          // 步数
    WHNotifyDataTypeRespiratoryRate,    // 呼吸频率
    WHNotifyDataTypePower,              // 电量
    WHNotifyDataTypeSignal,             // 信号强度
    WHNotifyDataTypeLeadOff,            // 导联脱落
    WHNotifyDataTypeVoltage,            // 电压
    WHNotifyDataTypeBreatheRate,        // 呼吸频率(新)
};

typedef NS_ENUM(NSInteger, WHDeviceInfoType) {
    WHDeviceInfoTypeDeviceName = 1,     // 设备名称
    WHDeviceInfoTypeHardwareVersion,    // 硬件版本
    WHDeviceInfoTypeFirmwareVersion,    // 固件版本
    WHDeviceInfoTypeSoftwareVersion,    // 软件版本
    WHDeviceInfoTypeSystemId,           // 系统ID
    WHDeviceInfoTypeManufacturer,       // 制造商
    WHDeviceInfoTypeModelName,          // 型号
    WHDeviceInfoTypeSerialNumber,       // 序列号
    WHDeviceInfoTypeLedState,           // LED状态
    WHDeviceInfoTypePowerOffTime,       // 自动关机时间
    WHDeviceInfoTypeSOSCount,           // SOS次数
};

typedef NS_ENUM(NSInteger, WHMonitorMode) {
    WHMonitorModeECG = 1,               // 心电模式
    WHMonitorModeRespiratory = 2,       // 呼吸模式
};

typedef NS_ENUM(NSInteger, WHEcgDataType) {
    WHEcgDataType48 = 1,                // 48字节数据包
    WHEcgDataType214,                   // 214字节数据包
    WHEcgDataType194,                   // 194字节数据包
    WHEcgDataType182,                   // 182字节数据包
};

#pragma mark - Block 定义
/// ECG 原始数据回调 (3导联数据 + 重力数据)
typedef void (^WHEcgDataBlock)(NSArray<NSArray<NSNumber *> *> *ecgData, WHGravityModel * _Nullable gravity, WHEcgDataType dataType);

/// ECG 滤波后数据回调
typedef void (^WHEcgFilteredDataBlock)(NSArray<NSArray<NSNumber *> *> *ecgData, WHEcgDataType dataType);

/// 通知数据回调 (心率、电量、信号等)
typedef void (^WHNotifyDataBlock)(WHNotifyDataType dataType, int value);

/// 设备信息回调
typedef void (^WHDeviceInfoBlock)(WHDeviceInfoType infoType, id data);

#pragma mark - WHBleDevice
@interface WHBleDevice : NSObject

/// 代理
@property (nonatomic, weak, nullable) id<WHBleDeviceDelegate> delegate;

#pragma mark - 设备基本信息
/// 设备 UUID
@property (nonatomic, copy, readonly) NSString *identifier;

/// 设备名称
@property (nonatomic, copy, readonly) NSString *deviceName;

/// 设备型号
@property (nonatomic, copy, readonly) NSString *deviceModel;

/// 硬件版本
@property (nonatomic, copy, readonly, nullable) NSString *hardwareVersion;

/// 硬件版本号（数字）
@property (nonatomic, assign, readonly) NSInteger hardwareVersionNumber;

/// 固件版本
@property (nonatomic, copy, readonly, nullable) NSString *firmwareVersion;

/// 软件版本
@property (nonatomic, copy, readonly, nullable) NSString *softwareVersion;

/// 系统ID
@property (nonatomic, copy, readonly, nullable) NSString *systemId;

/// 序列号
@property (nonatomic, copy, readonly, nullable) NSString *serialNumber;

#pragma mark - 设备状态
/// 电量 (0-100)
@property (nonatomic, assign, readonly) NSInteger power;

/// 信号强度
@property (nonatomic, assign, readonly) NSInteger signalStrength;

/// 电压
@property (nonatomic, assign, readonly) NSInteger voltage;

/// 导联脱落状态描述
@property (nonatomic, copy, readonly, nullable) NSString *leadOffStatus;

/// LED开关状态
@property (nonatomic, assign, readonly) BOOL ledEnabled;

/// 自动关机时间（分钟）
@property (nonatomic, copy, readonly, nullable) NSString *autoPowerOffTime;

/// SOS次数
@property (nonatomic, copy, readonly, nullable) NSString *sosCount;

/// 是否已连接
@property (nonatomic, assign, readonly) BOOL isConnected;

/// 采样率
@property (nonatomic, assign, readonly) int sampleRate;

/// 当前监测模式
@property (nonatomic, assign) WHMonitorMode monitorMode;

#pragma mark - Block 回调
/// ECG 数据回调
@property (nonatomic, copy, nullable) WHEcgDataBlock onEcgData;

/// ECG 滤波数据回调
@property (nonatomic, copy, nullable) WHEcgFilteredDataBlock onEcgFilteredData;

/// 通知数据回调
@property (nonatomic, copy, nullable) WHNotifyDataBlock onNotifyData;

/// 设备信息回调
@property (nonatomic, copy, nullable) WHDeviceInfoBlock onDeviceInfo;

#pragma mark - 设备操作

/// 读取电量
- (void)readPower;

/// 读取设备名称
- (void)readDeviceName;

/// 读取设备信息
- (void)readDeviceInfo;

/// 读取信号强度
- (void)readSignalStrength;

/// 获取硬件版本
- (void)getHardwareVersion;

/// 设置监测模式
/// @param mode 监测模式 (1:心电, 2:呼吸)
- (void)setMonitorMode:(WHMonitorMode)mode;

/// 设置自动关机时间和SOS次数
/// @param minutes 自动关机时间（分钟）
/// @param sosCount SOS触发次数
- (void)setAutoPowerOffTime:(int)minutes sosCount:(int)sosCount;

/// 设置LED开关
/// @param enabled 是否开启
- (void)setLedEnabled:(BOOL)enabled;

/// 读取LED和设置信息
- (void)getLedSettings;

/// 闪光灯开关
/// @param open 是否开启
- (void)setFlashEnabled:(BOOL)open;

/// 发送单导联模式命令
- (void)sendSingleLeadMode;

/// 发送三导联模式命令
- (void)sendTripleLeadMode;

@end

#pragma mark - WHBleDeviceDelegate
@protocol WHBleDeviceDelegate <NSObject>

@optional

/// 收到 ECG 数据
/// @param device 设备
/// @param ecgData 3导联 ECG 数据
/// @param gravity 重力数据
/// @param dataType 数据类型
- (void)device:(WHBleDevice *)device
didReceiveEcgData:(NSArray<NSArray<NSNumber *> *> *)ecgData
       gravity:(nullable WHGravityModel *)gravity
      dataType:(WHEcgDataType)dataType;

/// 收到滤波后的 ECG 数据
/// @param device 设备
/// @param ecgData 滤波后的 3导联数据
/// @param dataType 数据类型
- (void)device:(WHBleDevice *)device
didReceiveFilteredEcgData:(NSArray<NSArray<NSNumber *> *> *)ecgData
      dataType:(WHEcgDataType)dataType;

/// 收到通知数据
/// @param device 设备
/// @param dataType 数据类型
/// @param value 数据值
- (void)device:(WHBleDevice *)device
didReceiveNotifyData:(WHNotifyDataType)dataType
         value:(int)value;

/// 收到设备信息
/// @param device 设备
/// @param infoType 信息类型
/// @param data 信息数据
- (void)device:(WHBleDevice *)device
didReceiveDeviceInfo:(WHDeviceInfoType)infoType
          data:(id)data;

/// 导联脱落状态变化
/// @param device 设备
/// @param status 状态描述
- (void)device:(WHBleDevice *)device
didUpdateLeadOffStatus:(NSString *)status;

/// 电量变化
/// @param device 设备
/// @param power 电量 (0-100)
- (void)device:(WHBleDevice *)device
didUpdatePower:(NSInteger)power;

@end

NS_ASSUME_NONNULL_END

