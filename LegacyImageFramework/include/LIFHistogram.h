//
//  LIFHistogram.h
//  LegacyImageFramework
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Per-channel luminance/RGB histogram of an image, 256 bins per channel.
NS_SWIFT_NAME(LegacyHistogram)
@interface LIFHistogram : NSObject

@property (nonatomic, readonly) NSArray<NSNumber *> *red;
@property (nonatomic, readonly) NSArray<NSNumber *> *green;
@property (nonatomic, readonly) NSArray<NSNumber *> *blue;
@property (nonatomic, readonly) NSArray<NSNumber *> *luminance;

/// Total number of pixels sampled.
@property (nonatomic, readonly) NSUInteger pixelCount;

/// Computes a histogram by rendering the image into an RGBA8 buffer and
/// binning every pixel. Returns nil when the image has no CGImage backing
/// or rendering fails.
+ (nullable instancetype)histogramForImage:(UIImage *)image NS_SWIFT_NAME(histogram(for:));

@end

NS_ASSUME_NONNULL_END
