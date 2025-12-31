//
//  WHBandPassFilter.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHBandPassFilter.h"
#import "WHButterworth.h"

@interface WHBandPassFilter ()

@property (nonatomic, strong) WHButterworth *filter;

@end

@implementation WHBandPassFilter

- (instancetype)initWithSampleRate:(int)sampleRate {
    self = [super init];
    if (self) {
        _filter = [[WHButterworth alloc] init];
        [_filter bandPassWithOrder:1 sampleRate:sampleRate centerFrequency:75.25 widthFrequency:149.5];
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

