//
//  WHLowPassFilter.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHLowPassFilter.h"
#import "WHButterworth.h"

@interface WHLowPassFilter ()

@property (nonatomic, strong) WHButterworth *filter;

@end

@implementation WHLowPassFilter

- (instancetype)initWithSampleRate:(int)sampleRate {
    self = [super init];
    if (self) {
        _filter = [[WHButterworth alloc] init];
        // 40Hz 低通滤波器
        [_filter lowPassWithOrder:2 sampleRate:sampleRate cutoffFrequency:40];
    }
    return self;
}

- (NSArray<NSNumber *> *)applyFilter:(NSArray<NSNumber *> *)inputSignal {
    NSMutableArray<NSNumber *> *outputSignal = [NSMutableArray arrayWithCapacity:inputSignal.count];
    
    for (NSNumber *input in inputSignal) {
        double filteredValue = [self.filter filter:input.doubleValue];
        [outputSignal addObject:@(filteredValue)];
    }
    
    return outputSignal;
}

- (void)reset {
    [self.filter reset];
}

@end

