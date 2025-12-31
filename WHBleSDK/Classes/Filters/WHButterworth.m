//
//  WHButterworth.m
//  WHBleSDK
//
//  Copyright © 2025. All rights reserved.
//

#import "WHButterworth.h"

// 简化版 Butterworth 滤波器实现
// 基于二阶节 (Biquad) 级联

@interface WHBiquadSection : NSObject

@property (nonatomic, assign) double b0, b1, b2;
@property (nonatomic, assign) double a1, a2;
@property (nonatomic, assign) double z1, z2;

- (double)process:(double)input;
- (void)reset;

@end

@implementation WHBiquadSection

- (double)process:(double)input {
    double output = _b0 * input + _z1;
    _z1 = _b1 * input - _a1 * output + _z2;
    _z2 = _b2 * input - _a2 * output;
    return output;
}

- (void)reset {
    _z1 = 0;
    _z2 = 0;
}

@end

@interface WHButterworth ()

@property (nonatomic, strong) NSMutableArray<WHBiquadSection *> *sections;

@end

@implementation WHButterworth

- (instancetype)init {
    self = [super init];
    if (self) {
        _sections = [NSMutableArray array];
    }
    return self;
}

- (void)lowPassWithOrder:(int)order sampleRate:(double)sampleRate cutoffFrequency:(double)cutoffFrequency {
    [self.sections removeAllObjects];
    
    double wc = 2.0 * M_PI * cutoffFrequency / sampleRate;
    double wc2 = tan(wc / 2.0);
    
    int pairs = order / 2;
    
    for (int i = 0; i < pairs; i++) {
        double theta = M_PI * (2.0 * i + 1) / (2.0 * order);
        double alpha = -2.0 * cos(theta);
        
        double a0 = 1.0 + alpha * wc2 + wc2 * wc2;
        
        WHBiquadSection *section = [[WHBiquadSection alloc] init];
        section.b0 = wc2 * wc2 / a0;
        section.b1 = 2.0 * section.b0;
        section.b2 = section.b0;
        section.a1 = 2.0 * (wc2 * wc2 - 1.0) / a0;
        section.a2 = (1.0 + alpha * wc2 + wc2 * wc2 - 2.0 * alpha * wc2) / a0;
        
        [self.sections addObject:section];
    }
}

- (void)highPassWithOrder:(int)order sampleRate:(double)sampleRate cutoffFrequency:(double)cutoffFrequency {
    [self.sections removeAllObjects];
    
    double wc = 2.0 * M_PI * cutoffFrequency / sampleRate;
    double wc2 = tan(wc / 2.0);
    
    int pairs = order / 2;
    
    for (int i = 0; i < pairs; i++) {
        double theta = M_PI * (2.0 * i + 1) / (2.0 * order);
        double alpha = -2.0 * cos(theta);
        
        double a0 = 1.0 + alpha * wc2 + wc2 * wc2;
        
        WHBiquadSection *section = [[WHBiquadSection alloc] init];
        section.b0 = 1.0 / a0;
        section.b1 = -2.0 / a0;
        section.b2 = 1.0 / a0;
        section.a1 = 2.0 * (wc2 * wc2 - 1.0) / a0;
        section.a2 = (1.0 - alpha * wc2 + wc2 * wc2) / a0;
        
        [self.sections addObject:section];
    }
}

- (void)bandPassWithOrder:(int)order sampleRate:(double)sampleRate centerFrequency:(double)centerFrequency widthFrequency:(double)widthFrequency {
    [self.sections removeAllObjects];
    
    double f0 = centerFrequency / sampleRate;
    double bw = widthFrequency / sampleRate;
    double w0 = 2.0 * M_PI * f0;
    double alpha = sin(w0) * sinh(log(2.0) / 2.0 * bw * w0 / sin(w0));
    
    WHBiquadSection *section = [[WHBiquadSection alloc] init];
    double a0 = 1.0 + alpha;
    section.b0 = alpha / a0;
    section.b1 = 0;
    section.b2 = -alpha / a0;
    section.a1 = -2.0 * cos(w0) / a0;
    section.a2 = (1.0 - alpha) / a0;
    
    [self.sections addObject:section];
}

- (void)bandStopWithOrder:(int)order sampleRate:(double)sampleRate centerFrequency:(double)centerFrequency widthFrequency:(double)widthFrequency {
    [self.sections removeAllObjects];
    
    double f0 = centerFrequency / sampleRate;
    double bw = widthFrequency / sampleRate;
    double w0 = 2.0 * M_PI * f0;
    double alpha = sin(w0) * sinh(log(2.0) / 2.0 * bw * w0 / sin(w0));
    
    WHBiquadSection *section = [[WHBiquadSection alloc] init];
    double a0 = 1.0 + alpha;
    section.b0 = 1.0 / a0;
    section.b1 = -2.0 * cos(w0) / a0;
    section.b2 = 1.0 / a0;
    section.a1 = -2.0 * cos(w0) / a0;
    section.a2 = (1.0 - alpha) / a0;
    
    [self.sections addObject:section];
}

- (double)filter:(double)input {
    double output = input;
    for (WHBiquadSection *section in self.sections) {
        output = [section process:output];
    }
    return output;
}

- (void)reset {
    for (WHBiquadSection *section in self.sections) {
        [section reset];
    }
}

@end

