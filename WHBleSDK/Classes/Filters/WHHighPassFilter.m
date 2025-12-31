//
//  WHHighPassFilter.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHHighPassFilter.h"
#import "WHButterworth.h"

@interface WHHighPassFilter ()

@property (nonatomic, strong) WHButterworth *filter;

@end

@implementation WHHighPassFilter

- (instancetype)initWithSampleRate:(int)sampleRate {
    self = [super init];
    if (self) {
        _filter = [[WHButterworth alloc] init];
        // 0.5Hz 高通滤波器
        [_filter highPassWithOrder:2 sampleRate:sampleRate cutoffFrequency:0.5];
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

