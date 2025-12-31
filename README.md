# WHBleSDK

健康设备蓝牙 SDK - Amu 设备专用

## 功能特性

- 🔗 **蓝牙连接管理** - 扫描、连接、断开设备
- 📊 **ECG 数据采集** - 实时采集三导联心电数据
- 🔧 **信号滤波处理** - 带通、陷波、高通、低通滤波器
- ❤️ **心率计算** - 基于 R 波检测的实时心率计算
- ⚙️ **设备控制** - 读取设备信息、设置参数

## 安装

### CocoaPods

```ruby
pod 'WHBleSDK', :path => '../WHBleSDK'
```

### 手动安装

将 `WHBleSDK/Classes` 目录下的所有文件拖入你的项目中。

## 使用方法

### 1. 导入 SDK

```objc
#import <WHBleSDK/WHBleSDK.h>
```

### 2. 初始化蓝牙管理器

```objc
// 获取单例
WHBleManager *manager = [WHBleManager sharedManager];

// 设置代理
manager.delegate = self;
```

### 3. 扫描设备

```objc
// 开始扫描（30秒超时）
[manager startScanWithTimeout:30];

// 停止扫描
[manager stopScan];
```

### 4. 连接设备

```objc
// 方式一：通过设备对象连接
[manager connectDevice:device completion:^(WHBleDevice *device, NSError *error) {
    if (error) {
        NSLog(@"连接失败: %@", error);
    } else {
        NSLog(@"连接成功: %@", device.deviceName);
    }
}];

// 方式二：通过 identifier 连接
[manager connectWithIdentifier:@"device-uuid" completion:nil];
```

### 5. 接收数据

#### 使用代理方式

```objc
// 实现 WHBleDeviceDelegate

- (void)device:(WHBleDevice *)device 
didReceiveEcgData:(NSArray<NSArray<NSNumber *> *> *)ecgData 
       gravity:(WHGravityModel *)gravity 
      dataType:(WHEcgDataType)dataType {
    // ecgData[0] - Lead I
    // ecgData[1] - Lead II  
    // ecgData[2] - Lead III
    NSLog(@"收到 ECG 数据: %lu 个点", ecgData[0].count);
}

- (void)device:(WHBleDevice *)device 
didReceiveNotifyData:(WHNotifyDataType)dataType 
         value:(int)value {
    switch (dataType) {
        case WHNotifyDataTypeHeartRate:
            NSLog(@"心率: %d bpm", value);
            break;
        case WHNotifyDataTypePower:
            NSLog(@"电量: %d%%", value);
            break;
        default:
            break;
    }
}
```

#### 使用 Block 方式

```objc
device.onEcgData = ^(NSArray<NSArray<NSNumber *> *> *ecgData, 
                     WHGravityModel *gravity, 
                     WHEcgDataType dataType) {
    // 处理 ECG 数据
};

device.onNotifyData = ^(WHNotifyDataType dataType, int value) {
    // 处理通知数据
};
```

### 6. 设备控制

```objc
// 设置监测模式
[device setMonitorMode:WHMonitorModeECG];      // 心电模式
[device setMonitorMode:WHMonitorModeRespiratory]; // 呼吸模式

// 设置 LED 开关
[device setLedEnabled:YES];

// 设置自动关机时间和 SOS 次数
[device setAutoPowerOffTime:30 sosCount:3];

// 读取设备信息
[device readDeviceInfo];
```

### 7. 断开连接

```objc
// 断开当前连接
[manager disconnectWithType:WHBleDisconnectTypeManual];
```

## 代理方法

### WHBleManagerDelegate

```objc
// 蓝牙状态变化
- (void)bleManager:(WHBleManager *)manager didUpdateState:(WHBleState)state;

// 发现设备
- (void)bleManager:(WHBleManager *)manager didDiscoverDevice:(WHBleDevice *)device RSSI:(NSNumber *)RSSI;

// 连接成功
- (void)bleManager:(WHBleManager *)manager didConnectDevice:(WHBleDevice *)device;

// 连接失败
- (void)bleManager:(WHBleManager *)manager didFailToConnectDevice:(WHBleDevice *)device error:(NSError *)error;

// 断开连接
- (void)bleManager:(WHBleManager *)manager didDisconnectDevice:(WHBleDevice *)device type:(WHBleDisconnectType)type error:(NSError *)error;
```

### WHBleDeviceDelegate

```objc
// ECG 数据
- (void)device:(WHBleDevice *)device didReceiveEcgData:(NSArray<NSArray<NSNumber *> *> *)ecgData gravity:(WHGravityModel *)gravity dataType:(WHEcgDataType)dataType;

// 滤波后 ECG 数据
- (void)device:(WHBleDevice *)device didReceiveFilteredEcgData:(NSArray<NSArray<NSNumber *> *> *)ecgData dataType:(WHEcgDataType)dataType;

// 通知数据 (心率、电量等)
- (void)device:(WHBleDevice *)device didReceiveNotifyData:(WHNotifyDataType)dataType value:(int)value;

// 设备信息
- (void)device:(WHBleDevice *)device didReceiveDeviceInfo:(WHDeviceInfoType)infoType data:(id)data;

// 电量变化
- (void)device:(WHBleDevice *)device didUpdatePower:(NSInteger)power;

// 导联脱落状态
- (void)device:(WHBleDevice *)device didUpdateLeadOffStatus:(NSString *)status;
```

## 数据类型说明

### ECG 数据类型

| 类型 | 数据包大小 | 每包点数 | 说明 |
|------|-----------|---------|------|
| WHEcgDataType48 | 48 字节 | 5 点 | 标准数据包 |
| WHEcgDataType194 | 194 字节 | 30 点 | 新版协议 |
| WHEcgDataType214 | 214 字节 | 50 点 | 旧版协议 |

### 通知数据类型

| 类型 | 说明 |
|------|------|
| WHNotifyDataTypeHeartRate | 心率 (bpm) |
| WHNotifyDataTypePower | 电量 (0-100) |
| WHNotifyDataTypeSignal | 信号强度 (dBm) |
| WHNotifyDataTypeVoltage | 电压 (mV) |
| WHNotifyDataTypeBreatheRate | 呼吸频率 |
| WHNotifyDataTypeLeadOff | 导联脱落 |

## 权限配置

在 `Info.plist` 中添加蓝牙权限：

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>需要蓝牙权限来连接健康监测设备</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>需要蓝牙权限来连接健康监测设备</string>
```

## 系统要求

- iOS 12.0+
- Xcode 12.0+

## 许可证

MIT License

