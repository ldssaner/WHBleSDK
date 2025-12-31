//
//  WHBleDevice.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHBleDevice.h"
#import "WHBleDevice+Internal.h"
#import "WHGravityModel.h"
#import "WHDataUtils.h"
#import "WHCRC8Utils.h"
#import "WHBleDataParser.h"

// 服务和特征值 UUID
static NSString * const kPowerUUID = @"2A19";
static NSString * const kDeviceNameUUID = @"2A00";
static NSString * const kManufacturerNameUUID = @"2A29";
static NSString * const kModelNameUUID = @"2A24";
static NSString * const kHardwareVersionUUID = @"2A27";
static NSString * const kFirmwareVersionUUID = @"2A26";
static NSString * const kSoftwareVersionUUID = @"2A18";
static NSString * const kSystemIdUUID = @"2A23";
static NSString * const kEcgDataUUID = @"6E400003-B5A3-F393-E0A9-E50E24DCCA9E";
static NSString * const kWriteUUID = @"6E400002-B5A3-F393-E0A9-E50E24DCCA9E";

@interface WHBleDevice () <CBPeripheralDelegate>

@property (nonatomic, strong) CBPeripheral *internalPeripheral;
@property (nonatomic, strong) CBCharacteristic *powerCharacteristic;
@property (nonatomic, strong) CBCharacteristic *deviceNameCharacteristic;
@property (nonatomic, strong) CBCharacteristic *manufacturerCharacteristic;
@property (nonatomic, strong) CBCharacteristic *modelCharacteristic;
@property (nonatomic, strong) CBCharacteristic *hardwareVersionCharacteristic;
@property (nonatomic, strong) CBCharacteristic *firmwareVersionCharacteristic;
@property (nonatomic, strong) CBCharacteristic *softwareVersionCharacteristic;
@property (nonatomic, strong) CBCharacteristic *systemIdCharacteristic;
@property (nonatomic, strong) CBCharacteristic *ecgCharacteristic;
@property (nonatomic, strong) CBCharacteristic *writeCharacteristic;

@property (nonatomic, strong) WHBleDataParser *dataParser;
@property (nonatomic, strong) NSTimer *batteryTimer;
@property (nonatomic, assign) NSTimeInterval lastHeartRateTimestamp;

// 可写属性
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *deviceName;
@property (nonatomic, copy, readwrite) NSString *deviceModel;
@property (nonatomic, copy, readwrite) NSString *hardwareVersion;
@property (nonatomic, assign, readwrite) NSInteger hardwareVersionNumber;
@property (nonatomic, copy, readwrite) NSString *firmwareVersion;
@property (nonatomic, copy, readwrite) NSString *softwareVersion;
@property (nonatomic, copy, readwrite) NSString *systemId;
@property (nonatomic, copy, readwrite) NSString *serialNumber;
@property (nonatomic, assign, readwrite) NSInteger power;
@property (nonatomic, assign, readwrite) NSInteger signalStrength;
@property (nonatomic, assign, readwrite) NSInteger voltage;
@property (nonatomic, copy, readwrite) NSString *leadOffStatus;
@property (nonatomic, assign, readwrite) BOOL ledEnabled;
@property (nonatomic, copy, readwrite) NSString *autoPowerOffTime;
@property (nonatomic, copy, readwrite) NSString *sosCount;
@property (nonatomic, assign, readwrite) BOOL isConnected;
@property (nonatomic, assign, readwrite) int sampleRate;

@end

@implementation WHBleDevice

#pragma mark - Initialization

- (instancetype)initWithPeripheral:(CBPeripheral *)peripheral {
    self = [super init];
    if (self) {
        _internalPeripheral = peripheral;
        _identifier = peripheral.identifier.UUIDString;
        _deviceName = peripheral.name ?: @"";
        _deviceModel = peripheral.name ?: @"";
        _sampleRate = 250;
        _monitorMode = WHMonitorModeECG;
        _dataParser = [[WHBleDataParser alloc] init];
        [self setupDataParserCallbacks];
    }
    return self;
}

- (CBPeripheral *)peripheral {
    return self.internalPeripheral;
}

#pragma mark - Connection Handling

- (void)handleConnectionSuccess {
    _isConnected = YES;
    self.internalPeripheral.delegate = self;
    
    // 发现服务
    [self.internalPeripheral discoverServices:[self getServiceUUIDs]];
    
    // 启动电量定时器
    [self startBatteryTimer];
}

- (void)handleDisconnection {
    _isConnected = NO;
    [self stopBatteryTimer];
}

- (NSArray<CBUUID *> *)getServiceUUIDs {
    return @[
        [CBUUID UUIDWithString:@"1800"],
        [CBUUID UUIDWithString:@"180F"],
        [CBUUID UUIDWithString:@"180A"],
        [CBUUID UUIDWithString:@"6e400001-b5a3-f393-e0a9-e50e24dcca9e"]
    ];
}

#pragma mark - Data Parser Callbacks

- (void)setupDataParserCallbacks {
    __weak typeof(self) weakSelf = self;
    
    self.dataParser.onEcgData = ^(NSArray<NSArray<NSNumber *> *> *ecgData, WHGravityModel *gravity, WHEcgDataType dataType) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        
        if (strongSelf.onEcgData) {
            strongSelf.onEcgData(ecgData, gravity, dataType);
        }
        if ([strongSelf.delegate respondsToSelector:@selector(device:didReceiveEcgData:gravity:dataType:)]) {
            [strongSelf.delegate device:strongSelf didReceiveEcgData:ecgData gravity:gravity dataType:dataType];
        }
    };
    
    self.dataParser.onEcgFilteredData = ^(NSArray<NSArray<NSNumber *> *> *ecgData, WHEcgDataType dataType) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        
        if (strongSelf.onEcgFilteredData) {
            strongSelf.onEcgFilteredData(ecgData, dataType);
        }
        if ([strongSelf.delegate respondsToSelector:@selector(device:didReceiveFilteredEcgData:dataType:)]) {
            [strongSelf.delegate device:strongSelf didReceiveFilteredEcgData:ecgData dataType:dataType];
        }
    };
    
    self.dataParser.onNotifyData = ^(WHNotifyDataType dataType, int value) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        
        // 更新内部状态
        switch (dataType) {
            case WHNotifyDataTypePower:
                strongSelf.power = value;
                if ([strongSelf.delegate respondsToSelector:@selector(device:didUpdatePower:)]) {
                    [strongSelf.delegate device:strongSelf didUpdatePower:value];
                }
                break;
            case WHNotifyDataTypeSignal:
                strongSelf.signalStrength = value;
                break;
            case WHNotifyDataTypeVoltage:
                strongSelf.voltage = value;
                break;
            case WHNotifyDataTypeHeartRate:
                strongSelf.lastHeartRateTimestamp = [[NSDate date] timeIntervalSince1970];
                break;
            default:
                break;
        }
        
        if (strongSelf.onNotifyData) {
            strongSelf.onNotifyData(dataType, value);
        }
        if ([strongSelf.delegate respondsToSelector:@selector(device:didReceiveNotifyData:value:)]) {
            [strongSelf.delegate device:strongSelf didReceiveNotifyData:dataType value:value];
        }
    };
    
    self.dataParser.onDeviceInfo = ^(WHDeviceInfoType infoType, id data) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        
        // 更新内部状态
        switch (infoType) {
            case WHDeviceInfoTypeHardwareVersion:
                strongSelf.hardwareVersion = (NSString *)data;
                strongSelf.hardwareVersionNumber = [[strongSelf.hardwareVersion stringByTrimmingCharactersInSet:
                                                     [[NSCharacterSet decimalDigitCharacterSet] invertedSet]] integerValue];
                break;
            case WHDeviceInfoTypeFirmwareVersion:
                strongSelf.firmwareVersion = (NSString *)data;
                break;
            case WHDeviceInfoTypeSoftwareVersion:
                strongSelf.softwareVersion = (NSString *)data;
                break;
            case WHDeviceInfoTypeSystemId:
                strongSelf.systemId = (NSString *)data;
                break;
            case WHDeviceInfoTypeSerialNumber:
                strongSelf.serialNumber = (NSString *)data;
                break;
            case WHDeviceInfoTypeLedState:
                strongSelf.ledEnabled = [(NSNumber *)data boolValue];
                break;
            case WHDeviceInfoTypePowerOffTime:
                strongSelf.autoPowerOffTime = (NSString *)data;
                break;
            case WHDeviceInfoTypeSOSCount:
                strongSelf.sosCount = (NSString *)data;
                break;
            default:
                break;
        }
        
        if (strongSelf.onDeviceInfo) {
            strongSelf.onDeviceInfo(infoType, data);
        }
        if ([strongSelf.delegate respondsToSelector:@selector(device:didReceiveDeviceInfo:data:)]) {
            [strongSelf.delegate device:strongSelf didReceiveDeviceInfo:infoType data:data];
        }
    };
    
    self.dataParser.onLeadOffStatus = ^(NSString *status) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        
        strongSelf.leadOffStatus = status;
        if ([strongSelf.delegate respondsToSelector:@selector(device:didUpdateLeadOffStatus:)]) {
            [strongSelf.delegate device:strongSelf didUpdateLeadOffStatus:status];
        }
    };
}

#pragma mark - Battery Timer

- (void)startBatteryTimer {
    [self stopBatteryTimer];
    self.batteryTimer = [NSTimer scheduledTimerWithTimeInterval:5.0
                                                         target:self
                                                       selector:@selector(batteryTimerFired)
                                                       userInfo:nil
                                                        repeats:YES];
}

- (void)stopBatteryTimer {
    if (self.batteryTimer) {
        [self.batteryTimer invalidate];
        self.batteryTimer = nil;
    }
}

- (void)batteryTimerFired {
    [self readSignalStrength];
    [self readPower];
    
    // 检查心率超时
    NSTimeInterval currentTimestamp = [[NSDate date] timeIntervalSince1970];
    if (currentTimestamp - self.lastHeartRateTimestamp > 4.0) {
        if (self.onNotifyData) {
            self.onNotifyData(WHNotifyDataTypeHeartRate, 0);
        }
    }
}

#pragma mark - CBPeripheralDelegate

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverServices:(NSError *)error {
    for (CBService *service in peripheral.services) {
        NSLog(@"[WHBleSDK] 发现服务: %@", service.UUID.UUIDString);
        
        if ([service.UUID isEqual:[CBUUID UUIDWithString:@"1800"]]) {
            [peripheral discoverCharacteristics:@[[CBUUID UUIDWithString:kDeviceNameUUID]] forService:service];
        } else if ([service.UUID isEqual:[CBUUID UUIDWithString:@"180F"]]) {
            [peripheral discoverCharacteristics:@[[CBUUID UUIDWithString:kPowerUUID]] forService:service];
        } else if ([service.UUID isEqual:[CBUUID UUIDWithString:@"180A"]]) {
            [peripheral discoverCharacteristics:@[
                [CBUUID UUIDWithString:kHardwareVersionUUID],
                [CBUUID UUIDWithString:kFirmwareVersionUUID],
                [CBUUID UUIDWithString:kSoftwareVersionUUID],
                [CBUUID UUIDWithString:kSystemIdUUID],
                [CBUUID UUIDWithString:kManufacturerNameUUID],
                [CBUUID UUIDWithString:kModelNameUUID]
            ] forService:service];
        } else if ([service.UUID isEqual:[CBUUID UUIDWithString:@"6e400001-b5a3-f393-e0a9-e50e24dcca9e"]]) {
            [peripheral discoverCharacteristics:@[
                [CBUUID UUIDWithString:kEcgDataUUID],
                [CBUUID UUIDWithString:kWriteUUID]
            ] forService:service];
        }
    }
}

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverCharacteristicsForService:(CBService *)service error:(NSError *)error {
    for (CBCharacteristic *characteristic in service.characteristics) {
        NSLog(@"[WHBleSDK] 发现特征: %@", characteristic.UUID.UUIDString);
        
        NSString *uuidString = characteristic.UUID.UUIDString;
        
        if ([uuidString isEqualToString:kPowerUUID]) {
            self.powerCharacteristic = characteristic;
            [peripheral setNotifyValue:YES forCharacteristic:characteristic];
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kDeviceNameUUID]) {
            self.deviceNameCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kManufacturerNameUUID]) {
            self.manufacturerCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kModelNameUUID]) {
            self.modelCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kHardwareVersionUUID]) {
            self.hardwareVersionCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kFirmwareVersionUUID]) {
            self.firmwareVersionCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kSoftwareVersionUUID]) {
            self.softwareVersionCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString isEqualToString:kSystemIdUUID]) {
            self.systemIdCharacteristic = characteristic;
            [peripheral readValueForCharacteristic:characteristic];
        } else if ([uuidString caseInsensitiveCompare:kEcgDataUUID] == NSOrderedSame) {
            self.ecgCharacteristic = characteristic;
            [peripheral setNotifyValue:YES forCharacteristic:characteristic];
        } else if ([uuidString caseInsensitiveCompare:kWriteUUID] == NSOrderedSame) {
            self.writeCharacteristic = characteristic;
            [peripheral setNotifyValue:YES forCharacteristic:characteristic];
            // 连接成功后获取设置信息
            [self getLedSettings];
            [self getHardwareVersion];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self getHardwareVersion];
            });
            [self getSerialNumber];
        }
    }
}

- (void)peripheral:(CBPeripheral *)peripheral didUpdateValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    if (!characteristic.value) return;
    
    NSString *uuidString = characteristic.UUID.UUIDString;
    
    // ECG 数据
    if ([uuidString caseInsensitiveCompare:kEcgDataUUID] == NSOrderedSame) {
        [self.dataParser parseEcgData:characteristic.value mode:self.monitorMode];
    }
    // 写入特征返回
    else if ([uuidString caseInsensitiveCompare:kWriteUUID] == NSOrderedSame) {
        [self.dataParser parseWriteResponse:characteristic.value];
    }
    // 电量
    else if ([uuidString isEqualToString:kPowerUUID]) {
        [self.dataParser parsePowerData:characteristic.value];
    }
    // 设备名称
    else if ([uuidString isEqualToString:kDeviceNameUUID]) {
        NSString *name = [[NSString alloc] initWithData:characteristic.value encoding:NSUTF8StringEncoding];
        if (name) {
            self.deviceName = name;
            if (self.onDeviceInfo) {
                self.onDeviceInfo(WHDeviceInfoTypeDeviceName, name);
            }
        }
    }
    // 固件版本
    else if ([uuidString isEqualToString:kFirmwareVersionUUID]) {
        NSString *version = [[NSString alloc] initWithData:characteristic.value encoding:NSUTF8StringEncoding];
        if (version) {
            self.firmwareVersion = version;
            if (self.onDeviceInfo) {
                self.onDeviceInfo(WHDeviceInfoTypeFirmwareVersion, version);
            }
        }
    }
    // 其他设备信息...
}

- (void)peripheral:(CBPeripheral *)peripheral didReadRSSI:(NSNumber *)RSSI error:(NSError *)error {
    if (error) {
        NSLog(@"[WHBleSDK] 读取 RSSI 失败: %@", error);
        return;
    }
    self.signalStrength = RSSI.integerValue;
    if (self.onNotifyData) {
        self.onNotifyData(WHNotifyDataTypeSignal, RSSI.intValue);
    }
}

#pragma mark - Device Operations

- (void)readPower {
    if (self.powerCharacteristic) {
        [self.internalPeripheral readValueForCharacteristic:self.powerCharacteristic];
    }
}

- (void)readDeviceName {
    if (self.deviceNameCharacteristic) {
        [self.internalPeripheral readValueForCharacteristic:self.deviceNameCharacteristic];
    }
}

- (void)readDeviceInfo {
    [self readPower];
    [self readDeviceName];
    [self getHardwareVersion];
}

- (void)readSignalStrength {
    [self.internalPeripheral readRSSI];
}

- (void)getHardwareVersion {
    [self sendCommand:0x02 data:nil];
}

- (void)getSerialNumber {
    [self sendCommand:0x0a data:nil];
}

- (void)setMonitorMode:(WHMonitorMode)mode {
    _monitorMode = mode;
    self.dataParser.currentMode = (int)mode;
    
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:5];
    uint8_t byteArray[5];
    byteArray[0] = 5;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 0x0d;
    byteArray[3] = (mode == WHMonitorModeECG) ? 0x01 : 0x02;
    byteArray[4] = [WHCRC8Utils calculateCRC8:byteArray length:5];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)setAutoPowerOffTime:(int)minutes sosCount:(int)sosCount {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:7];
    uint8_t byteArray[7];
    byteArray[0] = 7;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 0x0b;
    uint16_t value = (uint16_t)minutes;
    byteArray[3] = (value >> 8) & 0xFF;
    byteArray[4] = value & 0xFF;
    byteArray[5] = (uint8_t)sosCount;
    byteArray[6] = [WHCRC8Utils calculateCRC8:byteArray length:7];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)setLedEnabled:(BOOL)enabled {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:5];
    uint8_t byteArray[5];
    byteArray[0] = 5;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 0x0c;
    byteArray[3] = enabled ? 0x01 : 0x00;
    byteArray[4] = [WHCRC8Utils calculateCRC8:byteArray length:5];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)getLedSettings {
    [self sendCommand:0x0e data:nil];
}

- (void)setFlashEnabled:(BOOL)open {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:5];
    uint8_t byteArray[5];
    byteArray[0] = 5;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 8;
    byteArray[3] = open ? 1 : 2;
    byteArray[4] = [WHCRC8Utils calculateCRC8:byteArray length:5];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)sendSingleLeadMode {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:5];
    uint8_t byteArray[5];
    byteArray[0] = 5;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 1;
    byteArray[3] = 1;
    byteArray[4] = [WHCRC8Utils calculateCRC8:byteArray length:5];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)sendTripleLeadMode {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:5];
    uint8_t byteArray[5];
    byteArray[0] = 5;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = 1;
    byteArray[3] = 3;
    byteArray[4] = [WHCRC8Utils calculateCRC8:byteArray length:5];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

#pragma mark - Private Methods

- (void)sendCommand:(uint8_t)command data:(NSData *)data {
    NSMutableData *cmdData = [NSMutableData dataWithCapacity:4];
    uint8_t byteArray[4];
    byteArray[0] = 4;
    byteArray[1] = [WHDataUtils getIncrementNumber];
    byteArray[2] = command;
    byteArray[3] = [WHCRC8Utils calculateCRC8:byteArray length:4];
    [cmdData appendBytes:byteArray length:sizeof(byteArray)];
    
    [self writeData:cmdData];
}

- (void)writeData:(NSData *)data {
    if (self.writeCharacteristic && self.internalPeripheral) {
        [self.internalPeripheral writeValue:data
                          forCharacteristic:self.writeCharacteristic
                                       type:CBCharacteristicWriteWithResponse];
    }
}

@end

