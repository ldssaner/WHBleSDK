//
//  WHHeartRateCalculator.m
//  WHBleSDK
//
//  心率计算器 - 基于 R 波检测
//  Copyright © 2025. All rights reserved.
//

#import "WHHeartRateCalculator.h"

// 采样率 500Hz
static const int kSampleRate = 500;
// 窗口大小 (8秒)
static const int kWindowSize = 4000;
// 最小 RR 间期 (300ms, 200bpm)
static const int kMinRRInterval = 150;
// 最大 RR 间期 (2000ms, 30bpm)
static const int kMaxRRInterval = 1000;

@interface WHHeartRateCalculator ()

@property (nonatomic, strong) NSMutableArray<NSNumber *> *buffer;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *rrIntervals;
@property (nonatomic, assign) int sampleCount;
@property (nonatomic, assign) int lastPeakIndex;
@property (nonatomic, assign) float threshold;
@property (nonatomic, assign) float peakValue;
@property (nonatomic, assign) int peakIndex;
@property (nonatomic, assign) BOOL inRefractory;
@property (nonatomic, assign) int refractoryCount;

@end

@implementation WHHeartRateCalculator

- (instancetype)init {
    self = [super init];
    if (self) {
        _buffer = [NSMutableArray arrayWithCapacity:kWindowSize];
        _rrIntervals = [NSMutableArray array];
        _sampleCount = 0;
        _lastPeakIndex = -kMinRRInterval;
        _threshold = 0.5;
        _peakValue = 0;
        _peakIndex = 0;
        _inRefractory = NO;
        _refractoryCount = 0;
    }
    return self;
}

- (void)inputPoint:(float)point {
    // 添加到缓冲区
    [self.buffer addObject:@(point)];
    if (self.buffer.count > kWindowSize) {
        [self.buffer removeObjectAtIndex:0];
        _lastPeakIndex--;
    }
    
    _sampleCount++;
    
    // 不应期处理
    if (_inRefractory) {
        _refractoryCount++;
        if (_refractoryCount >= kMinRRInterval) {
            _inRefractory = NO;
            _refractoryCount = 0;
        }
        return;
    }
    
    // 动态阈值检测 R 波
    float absPoint = fabs(point);
    
    // 更新阈值
    _threshold = _threshold * 0.995 + absPoint * 0.005;
    
    // 检测峰值
    if (absPoint > _peakValue) {
        _peakValue = absPoint;
        _peakIndex = _sampleCount;
    }
    
    // 寻找下降沿，确认峰值
    if (_peakValue > _threshold * 1.5 && absPoint < _peakValue * 0.7) {
        int rrInterval = _peakIndex - _lastPeakIndex;
        
        if (rrInterval >= kMinRRInterval && rrInterval <= kMaxRRInterval) {
            [self.rrIntervals addObject:@(rrInterval)];
            
            // 保留最近的 RR 间期
            if (self.rrIntervals.count > 10) {
                [self.rrIntervals removeObjectAtIndex:0];
            }
            
            // 计算心率
            if (self.rrIntervals.count >= 3) {
                [self calculateHeartRate];
            }
            
            _lastPeakIndex = _peakIndex;
        }
        
        _peakValue = 0;
        _inRefractory = YES;
        _refractoryCount = 0;
    }
    
    // 超时重置峰值
    if (_sampleCount - _peakIndex > kMinRRInterval) {
        _peakValue = 0;
    }
}

- (void)calculateHeartRate {
    if (self.rrIntervals.count == 0) return;
    
    // 计算平均 RR 间期
    double sum = 0;
    for (NSNumber *interval in self.rrIntervals) {
        sum += interval.doubleValue;
    }
    double avgRR = sum / self.rrIntervals.count;
    
    // RR 间期转心率 (bpm)
    int bpm = (int)(60.0 * kSampleRate / avgRR);
    
    // 限制范围
    if (bpm < 30) bpm = 30;
    if (bpm > 200) bpm = 200;
    
    if (self.listener) {
        [self.listener didCalculateHeartRate:bpm];
    }
}

- (void)reset {
    [self.buffer removeAllObjects];
    [self.rrIntervals removeAllObjects];
    _sampleCount = 0;
    _lastPeakIndex = -kMinRRInterval;
    _threshold = 0.5;
    _peakValue = 0;
    _peakIndex = 0;
    _inRefractory = NO;
    _refractoryCount = 0;
}

@end

