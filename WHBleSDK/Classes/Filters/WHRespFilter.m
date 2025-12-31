//
//  WHRespFilter.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHRespFilter.h"
#import "WHButterworth.h"

@interface WHRespFilter ()

@property (nonatomic, strong) WHButterworth *lowPassFilter;
@property (nonatomic, strong) WHButterworth *highPassFilter;

@end

@implementation WHRespFilter

- (instancetype)init {
    self = [super init];
    if (self) {
        // 呼吸信号一般在 0.1-0.5 Hz 范围
        _lowPassFilter = [[WHButterworth alloc] init];
        [_lowPassFilter lowPassWithOrder:2 sampleRate:250 cutoffFrequency:0.5];
        
        _highPassFilter = [[WHButterworth alloc] init];
        [_highPassFilter highPassWithOrder:2 sampleRate:250 cutoffFrequency:0.1];
    }
    return self;
}

- (NSArray<NSNumber *> *)filterRespBatch:(NSArray<NSNumber *> *)inputSignal {
    NSMutableArray<NSNumber *> *outputSignal = [NSMutableArray arrayWithCapacity:inputSignal.count];
    
    for (NSNumber *input in inputSignal) {
        double value = [self.lowPassFilter filter:input.doubleValue];
        value = [self.highPassFilter filter:value];
        [outputSignal addObject:@(value)];
    }
    
    return outputSignal;
}

- (void)reset {
    [self.lowPassFilter reset];
    [self.highPassFilter reset];
}

@end

