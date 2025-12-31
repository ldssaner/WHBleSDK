//
//  WHBleDataParser.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHBleDataParser.h"
#import "WHGravityModel.h"
#import "WHDataUtils.h"
#import "WHBandPassFilter.h"
#import "WHNotchFilter.h"
#import "WHNotchFilter50.h"
#import "WHHighPassFilter.h"
#import "WHLowPassFilter.h"
#import "WHHeartRateCalculator.h"
#import "WHResample.h"
#import "WHRespFilter.h"

@interface WHBleDataParser () <WHHeartRateListener>

// 滤波器
@property (nonatomic, strong) WHBandPassFilter *bandPassFilterI;
@property (nonatomic, strong) WHBandPassFilter *bandPassFilterII;
@property (nonatomic, strong) WHBandPassFilter *bandPassFilterIII;
@property (nonatomic, strong) WHNotchFilter *notchFilterI;
@property (nonatomic, strong) WHNotchFilter *notchFilterII;
@property (nonatomic, strong) WHNotchFilter *notchFilterIII;
@property (nonatomic, strong) WHNotchFilter50 *notchFilter50I;
@property (nonatomic, strong) WHNotchFilter50 *notchFilter50II;
@property (nonatomic, strong) WHNotchFilter50 *notchFilter50III;
@property (nonatomic, strong) WHHighPassFilter *highPassFilter;
@property (nonatomic, strong) WHLowPassFilter *lowPassFilter;
@property (nonatomic, strong) WHRespFilter *respFilter;
@property (nonatomic, strong) WHHeartRateCalculator *heartRateCalculator;

// 数据包缓存
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSData *> *packetCache;
@property (nonatomic, assign) long lastSeq;
@property (nonatomic, assign) BOOL isFirstConnect;
@property (nonatomic, assign) NSInteger voltage;
@property (nonatomic, assign) BOOL canVibrate;

@end

@implementation WHBleDataParser

- (instancetype)init {
    self = [super init];
    if (self) {
        _currentMode = 1;
        _lastSeq = -2;
        _isFirstConnect = YES;
        _canVibrate = YES;
        _packetCache = [NSMutableDictionary dictionary];
        
        _heartRateCalculator = [[WHHeartRateCalculator alloc] init];
        _heartRateCalculator.listener = self;
    }
    return self;
}

- (void)reset {
    _lastSeq = -2;
    _isFirstConnect = YES;
    _canVibrate = YES;
    [_packetCache removeAllObjects];
    
    // 重置滤波器
    _bandPassFilterI = nil;
    _bandPassFilterII = nil;
    _bandPassFilterIII = nil;
    _notchFilterI = nil;
    _notchFilterII = nil;
    _notchFilterIII = nil;
    _notchFilter50I = nil;
    _notchFilter50II = nil;
    _notchFilter50III = nil;
    _highPassFilter = nil;
    _lowPassFilter = nil;
    _respFilter = nil;
}

#pragma mark - Filter Initialization

- (void)initializeFiltersIfNeeded {
    if (!_bandPassFilterI) {
        _bandPassFilterI = [[WHBandPassFilter alloc] initWithSampleRate:250];
    }
    if (!_bandPassFilterII) {
        _bandPassFilterII = [[WHBandPassFilter alloc] initWithSampleRate:250];
    }
    if (!_bandPassFilterIII) {
        _bandPassFilterIII = [[WHBandPassFilter alloc] initWithSampleRate:250];
    }
    if (!_notchFilterI) {
        _notchFilterI = [[WHNotchFilter alloc] initWithSampleRate:250];
    }
    if (!_notchFilterII) {
        _notchFilterII = [[WHNotchFilter alloc] initWithSampleRate:250];
    }
    if (!_notchFilterIII) {
        _notchFilterIII = [[WHNotchFilter alloc] initWithSampleRate:250];
    }
    if (!_notchFilter50I) {
        _notchFilter50I = [[WHNotchFilter50 alloc] initWithSampleRate:250];
    }
    if (!_notchFilter50II) {
        _notchFilter50II = [[WHNotchFilter50 alloc] initWithSampleRate:250];
    }
    if (!_notchFilter50III) {
        _notchFilter50III = [[WHNotchFilter50 alloc] initWithSampleRate:250];
    }
    if (!_highPassFilter) {
        _highPassFilter = [[WHHighPassFilter alloc] initWithSampleRate:250];
    }
    if (!_lowPassFilter) {
        _lowPassFilter = [[WHLowPassFilter alloc] initWithSampleRate:250];
    }
    if (!_respFilter) {
        _respFilter = [[WHRespFilter alloc] init];
    }
}

#pragma mark - Parse ECG Data

- (void)parseEcgData:(NSData *)data mode:(WHMonitorMode)mode {
    if (!data || data.length == 0) return;
    
    NSUInteger length = data.length;
    
    // 194 字节数据包 - 直接处理
    if (length == 194) {
        [self handleCompletePacket:data mode:mode];
        return;
    }
    
    // 182 + 20 字节分包处理
    if (length == 182 || length == 20) {
        NSData *seqData = [data subdataWithRange:NSMakeRange(0, 4)];
        int seq = [WHDataUtils byteArrayToInt4:seqData];
        NSNumber *key = @(seq);
        
        if (length == 182) {
            // 保存第一段
            self.packetCache[key] = data;
        } else if (length == 20) {
            NSData *firstPart = self.packetCache[key];
            if (firstPart) {
                // 拼接完整数据包
                NSMutableData *combined = [NSMutableData dataWithData:firstPart];
                NSData *secondPartPayload = [data subdataWithRange:NSMakeRange(8, 12)];
                [combined appendData:secondPartPayload];
                
                if (combined.length == 194) {
                    [self handleCompletePacket:combined mode:mode];
                }
                [self.packetCache removeObjectForKey:key];
            }
        }
        return;
    }
    
    // 48 字节数据包
    if (length == 48) {
        [self handle48BytePacket:data mode:mode];
        return;
    }
    
    // 214 字节数据包
    if (length == 214) {
        [self handle214BytePacket:data mode:mode];
    }
}

#pragma mark - Handle 194 Byte Packet

- (void)handleCompletePacket:(NSData *)data mode:(WHMonitorMode)mode {
    [self initializeFiltersIfNeeded];
    
    NSData *seqData = [data subdataWithRange:NSMakeRange(0, 4)];
    long seq = [WHDataUtils byteArrayToInt4:seqData];
    
    // 解析电压
    NSData *voltageData = [data subdataWithRange:NSMakeRange(6, 1)];
    long voltageInt = [WHDataUtils byteArrayToInt1:voltageData] * 20;
    if (_voltage != voltageInt) {
        _voltage = voltageInt;
        if (self.onNotifyData) {
            self.onNotifyData(WHNotifyDataTypeVoltage, (int)voltageInt);
        }
    }
    
    // 解析导联脱落状态
    [self parseLeadOffStatus:data];
    
    // 序列号处理
    if (_isFirstConnect) {
        _lastSeq = seq - 1;
        _isFirstConnect = NO;
    }
    
    // 丢包检测
    [self checkPacketLoss:seq dataType:WHEcgDataType194];
    _lastSeq = seq;
    
    // 解析加速度数据
    WHGravityModel *gravity = [self parseGravityData:data offset194:YES];
    
    // 解析 ECG 数据
    NSMutableArray<NSNumber *> *listI = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listII = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listIII = [NSMutableArray array];
    
    NSMutableArray<NSNumber *> *listFilterI = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterII = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterIII = [NSMutableArray array];
    
    for (int j = 0; j < 30; j++) {
        NSData *dataI = [data subdataWithRange:NSMakeRange(8 + j * 6, 3)];
        int oriI = [WHDataUtils byteArrayToInt:dataI];
        [listI addObject:@(oriI)];
        double oriD = [WHDataUtils convertToMillivolts24:oriI gain:3];
        [listFilterI addObject:@(oriD)];
        
        NSData *dataII = [data subdataWithRange:NSMakeRange(11 + j * 6, 3)];
        int oriII = [WHDataUtils byteArrayToInt:dataII];
        [listII addObject:@(oriII)];
        double oriIID = [WHDataUtils convertToMillivolts24:oriII gain:3];
        [listFilterII addObject:@(oriIID)];
        
        double oriIIID = oriIID - oriD;
        [listFilterIII addObject:@(oriIIID)];
    }
    
    // 心率计算
    NSArray<NSNumber *> *highPass = [_highPassFilter applyFilter:listFilterII];
    NSArray<NSNumber *> *resampled = [WHResample signalWithSignal:highPass oldFs:250 newFs:500];
    for (NSNumber *num in resampled) {
        [_heartRateCalculator inputPoint:num.floatValue];
    }
    
    // 滤波处理
    NSArray<NSNumber *> *signalBandPassI = [_bandPassFilterI applyFilter:listFilterI];
    NSArray<NSNumber *> *signalNotch50I = [_notchFilter50I applyFilter:signalBandPassI];
    NSArray<NSNumber *> *respiratoryFilter = [_notchFilterI applyFilter:signalNotch50I];
    
    if (mode == WHMonitorModeRespiratory) {
        respiratoryFilter = [_respFilter filterRespBatch:respiratoryFilter];
    }
    
    NSArray<NSNumber *> *signalBandPassII = [_bandPassFilterII applyFilter:listFilterII];
    NSArray<NSNumber *> *signalNotch50II = [_notchFilter50II applyFilter:signalBandPassII];
    NSArray<NSNumber *> *signalNotchFilterII = [_notchFilterII applyFilter:signalNotch50II];
    
    NSArray<NSNumber *> *signalBandPassIII = [_bandPassFilterIII applyFilter:listFilterIII];
    NSArray<NSNumber *> *signalNotch50III = [_notchFilter50III applyFilter:signalBandPassIII];
    NSArray<NSNumber *> *signalNotchFilterIII = [_notchFilterIII applyFilter:signalNotch50III];
    
    // 回调滤波数据
    if (self.onEcgFilteredData) {
        self.onEcgFilteredData(@[respiratoryFilter, signalNotchFilterII, signalNotchFilterIII], WHEcgDataType194);
    }
    
    // 回调原始数据
    if (self.onEcgData) {
        self.onEcgData(@[respiratoryFilter, signalNotchFilterII, signalNotchFilterIII], gravity, WHEcgDataType194);
    }
}

#pragma mark - Handle 48 Byte Packet

- (void)handle48BytePacket:(NSData *)data mode:(WHMonitorMode)mode {
    [self initializeFiltersIfNeeded];
    
    const uint8_t *bytes = data.bytes;
    int seq = bytes[47] & 0xFF;
    
    if (_isFirstConnect) {
        _lastSeq = seq - 1;
        _isFirstConnect = NO;
    }
    
    [self checkPacketLoss:seq dataType:WHEcgDataType48];
    _lastSeq = seq;
    
    NSMutableArray<NSNumber *> *listFilterI = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterII = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterIII = [NSMutableArray array];
    
    for (int j = 0; j < 5; j++) {
        NSData *dataI = [data subdataWithRange:NSMakeRange(j * 3, 3)];
        int ori = [WHDataUtils byteArrayToInt:dataI];
        [listFilterI addObject:@([WHDataUtils convertToMillivolts24:ori gain:6])];
    }
    
    for (int j = 0; j < 5; j++) {
        NSData *dataII = [data subdataWithRange:NSMakeRange(15 + j * 3, 3)];
        int ori = [WHDataUtils byteArrayToInt:dataII];
        [listFilterII addObject:@([WHDataUtils convertToMillivolts24:ori gain:6])];
    }
    
    for (int j = 0; j < 5; j++) {
        NSData *dataIII = [data subdataWithRange:NSMakeRange(30 + j * 3, 3)];
        int ori = [WHDataUtils byteArrayToInt:dataIII];
        [listFilterIII addObject:@([WHDataUtils convertToMillivolts24:ori gain:6])];
    }
    
    // 心率计算
    NSArray<NSNumber *> *highPass = [_highPassFilter applyFilter:listFilterI];
    NSArray<NSNumber *> *resampled = [WHResample signalWithSignal:highPass oldFs:250 newFs:500];
    for (NSNumber *num in resampled) {
        [_heartRateCalculator inputPoint:num.floatValue];
    }
    
    // 滤波处理
    NSArray<NSNumber *> *signalBandPassI = [_bandPassFilterI applyFilter:listFilterI];
    NSArray<NSNumber *> *signalNotch50I = [_notchFilter50I applyFilter:signalBandPassI];
    NSArray<NSNumber *> *signalNotchFilterI = [_notchFilterI applyFilter:signalNotch50I];
    
    NSArray<NSNumber *> *signalBandPassII = [_bandPassFilterII applyFilter:listFilterII];
    NSArray<NSNumber *> *signalNotch50II = [_notchFilter50II applyFilter:signalBandPassII];
    NSArray<NSNumber *> *signalNotchFilterII = [_notchFilterII applyFilter:signalNotch50II];
    
    NSArray<NSNumber *> *signalBandPassIII = [_bandPassFilterIII applyFilter:listFilterIII];
    NSArray<NSNumber *> *signalNotch50III = [_notchFilter50III applyFilter:signalBandPassIII];
    NSArray<NSNumber *> *signalNotchFilterIII = [_notchFilterIII applyFilter:signalNotch50III];
    
    if (self.onEcgFilteredData) {
        self.onEcgFilteredData(@[signalNotchFilterI, signalNotchFilterII, signalNotchFilterIII], WHEcgDataType48);
    }
    
    if (self.onEcgData) {
        self.onEcgData(@[signalNotchFilterI, signalNotchFilterII, signalNotchFilterIII], nil, WHEcgDataType48);
    }
}

#pragma mark - Handle 214 Byte Packet

- (void)handle214BytePacket:(NSData *)data mode:(WHMonitorMode)mode {
    [self initializeFiltersIfNeeded];
    
    NSData *seqData = [data subdataWithRange:NSMakeRange(0, 4)];
    long seq = [WHDataUtils byteArrayToInt4:seqData];
    
    if (_isFirstConnect) {
        _lastSeq = seq - 1;
        _isFirstConnect = NO;
    }
    
    [self checkPacketLoss:seq dataType:WHEcgDataType214];
    _lastSeq = seq;
    
    NSMutableArray<NSNumber *> *listFilterI = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterII = [NSMutableArray array];
    NSMutableArray<NSNumber *> *listFilterIII = [NSMutableArray array];
    
    for (int j = 0; j < 50; j++) {
        NSData *dataI = [data subdataWithRange:NSMakeRange(8 + j * 4, 2)];
        const uint8_t *dataIBytes = dataI.bytes;
        uint8_t bufferI[3] = {0, dataIBytes[0], dataIBytes[1]};
        int oriI = [WHDataUtils byteArrayToInt:[NSData dataWithBytes:bufferI length:3]];
        double oriD = [WHDataUtils convertToMillivolts16:oriI];
        [listFilterI addObject:@(oriD)];
        
        NSData *dataII = [data subdataWithRange:NSMakeRange(10 + j * 4, 2)];
        const uint8_t *dataIIBytes = dataII.bytes;
        uint8_t bufferII[3] = {0, dataIIBytes[0], dataIIBytes[1]};
        int oriII = [WHDataUtils byteArrayToInt:[NSData dataWithBytes:bufferII length:3]];
        double oriIID = [WHDataUtils convertToMillivolts16:oriII];
        [listFilterII addObject:@(oriIID)];
        
        double oriIIID = oriIID - oriD;
        [listFilterIII addObject:@(oriIIID)];
    }
    
    // 心率计算
    NSArray<NSNumber *> *highPass = [_highPassFilter applyFilter:listFilterI];
    NSArray<NSNumber *> *resampled = [WHResample signalWithSignal:highPass oldFs:250 newFs:500];
    for (NSNumber *num in resampled) {
        [_heartRateCalculator inputPoint:num.floatValue];
    }
    
    // 滤波处理
    NSArray<NSNumber *> *signalBandPassI = [_bandPassFilterI applyFilter:listFilterI];
    NSArray<NSNumber *> *signalNotch50I = [_notchFilter50I applyFilter:signalBandPassI];
    NSArray<NSNumber *> *signalNotchFilterI = [_notchFilterI applyFilter:signalNotch50I];
    
    NSArray<NSNumber *> *signalBandPassII = [_bandPassFilterII applyFilter:listFilterII];
    NSArray<NSNumber *> *signalNotch50II = [_notchFilter50II applyFilter:signalBandPassII];
    NSArray<NSNumber *> *signalNotchFilterII = [_notchFilterII applyFilter:signalNotch50II];
    
    NSArray<NSNumber *> *signalBandPassIII = [_bandPassFilterIII applyFilter:listFilterIII];
    NSArray<NSNumber *> *signalNotch50III = [_notchFilter50III applyFilter:signalBandPassIII];
    NSArray<NSNumber *> *signalNotchFilterIII = [_notchFilterIII applyFilter:signalNotch50III];
    
    if (self.onEcgFilteredData) {
        self.onEcgFilteredData(@[signalNotchFilterI, signalNotchFilterII, signalNotchFilterIII], WHEcgDataType214);
    }
    
    if (self.onEcgData) {
        self.onEcgData(@[listFilterI, listFilterII, listFilterIII], nil, WHEcgDataType214);
    }
}

#pragma mark - Parse Lead Off Status

- (void)parseLeadOffStatus:(NSData *)data {
    NSData *getoffDataLF = [data subdataWithRange:NSMakeRange(4, 1)];
    const uint8_t *offsetbytesLF = getoffDataLF.bytes;
    uint8_t leadoffLF = offsetbytesLF[0];
    
    BOOL isIn2nDisconnected = (leadoffLF & 0x08) != 0;
    BOOL isIn2pDisconnected = (leadoffLF & 0x04) != 0;
    BOOL isIn1nDisconnected = (leadoffLF & 0x02) != 0;
    BOOL isIn1pDisconnected = (leadoffLF & 0x01) != 0;
    
    NSString *getOffStr = @"";
    if (isIn1nDisconnected || isIn1pDisconnected || isIn2pDisconnected || isIn2nDisconnected) {
        if (isIn1nDisconnected || isIn2nDisconnected) {
            getOffStr = [getOffStr stringByAppendingString:@"RA "];
        }
        if (isIn1pDisconnected) {
            getOffStr = [getOffStr stringByAppendingString:@"LA "];
        }
        if (isIn2pDisconnected) {
            getOffStr = [getOffStr stringByAppendingString:@"LL "];
        }
        getOffStr = [getOffStr stringByAppendingString:@"导联脱落"];
        _canVibrate = NO;
    } else {
        _canVibrate = YES;
    }
    
    if (self.onLeadOffStatus) {
        self.onLeadOffStatus(getOffStr);
    }
}

#pragma mark - Parse Gravity Data

- (WHGravityModel *)parseGravityData:(NSData *)data offset194:(BOOL)is194 {
    const uint8_t *bytes = data.bytes;
    int xOffset = is194 ? 188 : 176;
    
    int extractX = [WHDataUtils extractAccelerationWithLowByte:bytes[xOffset] highByte:bytes[xOffset + 1]];
    int extractY = [WHDataUtils extractAccelerationWithLowByte:bytes[xOffset + 2] highByte:bytes[xOffset + 3]];
    int extractZ = [WHDataUtils extractAccelerationWithLowByte:bytes[xOffset + 4] highByte:bytes[xOffset + 5]];
    
    WHGravityModel *gravity = [[WHGravityModel alloc] init];
    gravity.x = [WHDataUtils convertToG:extractX];
    gravity.y = [WHDataUtils convertToG:extractY];
    gravity.z = [WHDataUtils convertToG:extractZ];
    
    NSData *offset5Data = [data subdataWithRange:NSMakeRange(5, 1)];
    const uint8_t *offsetbytes = offset5Data.bytes;
    uint8_t bit = offsetbytes[0];
    
    gravity.emergency = (bit & 0x08) != 0 ? 1 : 0;
    gravity.inactive = (bit & 0x10) != 0 ? 1 : 0;
    gravity.active = (bit & 0x20) != 0 ? 1 : 0;
    
    return gravity;
}

#pragma mark - Check Packet Loss

- (void)checkPacketLoss:(long)seq dataType:(WHEcgDataType)dataType {
    if (_lastSeq == -2) return;
    
    long gap = 0;
    if (seq < _lastSeq) {
        gap = seq + 100 - _lastSeq - 1;
    } else {
        gap = seq - _lastSeq - 1;
    }
    
    if (gap > 0) {
        NSLog(@"[WHBleSDK] 丢包: %ld 个", gap);
        
        // 发送丢包数据
        NSArray<NSNumber *> *lostData = @[@(99999), @(99999), @(99999), @(99999), @(99999)];
        for (int i = 0; i < gap; i++) {
            if (self.onEcgFilteredData) {
                self.onEcgFilteredData(@[lostData, lostData, lostData], dataType);
            }
            if (self.onEcgData) {
                self.onEcgData(@[lostData, lostData, lostData], nil, dataType);
            }
        }
    }
}

#pragma mark - Parse Write Response

- (void)parseWriteResponse:(NSData *)data {
    if (data.length < 3) return;
    
    NSData *codeData = [data subdataWithRange:NSMakeRange(2, 1)];
    uint8_t value = 0;
    [codeData getBytes:&value length:1];
    
    // 硬件版本
    if (value == 0x02 && data.length >= 7) {
        NSData *versionData = [data subdataWithRange:NSMakeRange(3, 4)];
        NSString *version = [[NSString alloc] initWithData:versionData encoding:NSASCIIStringEncoding];
        if (self.onDeviceInfo) {
            self.onDeviceInfo(WHDeviceInfoTypeHardwareVersion, version ?: @"");
        }
    }
    // 序列号
    else if (value == 0x0a && data.length >= 14) {
        NSData *snData = [data subdataWithRange:NSMakeRange(3, 11)];
        NSString *sn = [[NSString alloc] initWithData:snData encoding:NSASCIIStringEncoding];
        if (self.onDeviceInfo) {
            self.onDeviceInfo(WHDeviceInfoTypeSerialNumber, sn ?: @"");
        }
    }
    // LED 设置
    else if (value == 0x0e && data.length >= 7) {
        const uint8_t *bytes = data.bytes;
        NSInteger highByte = bytes[3] & 0xFF;
        NSInteger lowByte = bytes[4] & 0xFF;
        NSInteger timeout = (highByte << 8) | lowByte;
        int warningValue = bytes[5] & 0xFF;
        int ledState = bytes[6] & 0xFF;
        
        if (self.onDeviceInfo) {
            self.onDeviceInfo(WHDeviceInfoTypePowerOffTime, [NSString stringWithFormat:@"%ld", (long)timeout]);
            self.onDeviceInfo(WHDeviceInfoTypeLedState, @(ledState));
            self.onDeviceInfo(WHDeviceInfoTypeSOSCount, [NSString stringWithFormat:@"%d", warningValue]);
        }
    }
}

#pragma mark - Parse Power Data

- (void)parsePowerData:(NSData *)data {
    if (data.length == 0) return;
    
    int power = 0;
    [data getBytes:&power length:1];
    
    if (power >= 0 && power <= 100) {
        if (self.onNotifyData) {
            self.onNotifyData(WHNotifyDataTypePower, power);
        }
    }
}

#pragma mark - WHHeartRateListener

- (void)didCalculateHeartRate:(int)bpm {
    if (self.onNotifyData) {
        self.onNotifyData(WHNotifyDataTypeHeartRate, bpm);
    }
}

@end

