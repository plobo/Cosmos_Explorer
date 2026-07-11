//
//  LIFImageProcessor.h
//  LegacyImageFramework
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Error domain for all LegacyImageFramework failures.
FOUNDATION_EXPORT NSErrorDomain const LIFImageProcessorErrorDomain;

typedef NS_ERROR_ENUM(LIFImageProcessorErrorDomain, LIFImageProcessorError) {
    LIFImageProcessorErrorInvalidInput = 1,
    LIFImageProcessorErrorRenderFailed = 2,
};

/// Filter operations exposed to the host application.
typedef NS_ENUM(NSInteger, LIFImageOperation) {
    LIFImageOperationGrayscale = 0,
    LIFImageOperationSepia,
    LIFImageOperationBlur,
    LIFImageOperationSharpen,
    LIFImageOperationEdgeDetection,
    LIFImageOperationContrast,
    LIFImageOperationNoiseReduction,
} NS_SWIFT_NAME(LegacyImageOperation);

/// Battle-tested (i.e. old) image manipulation routines built on
/// Core Graphics and Core Image. All methods are synchronous and
/// thread-safe; the async variant dispatches onto a private queue.
NS_SWIFT_NAME(LegacyImageProcessor)
@interface LIFImageProcessor : NSObject

#pragma mark - Geometry

+ (nullable UIImage *)resizeImage:(UIImage *)image toSize:(CGSize)size;
+ (nullable UIImage *)cropImage:(UIImage *)image toRect:(CGRect)rect;
+ (nullable UIImage *)rotateImage:(UIImage *)image byDegrees:(CGFloat)degrees;

#pragma mark - Filters

+ (nullable UIImage *)grayscaleImage:(UIImage *)image;
+ (nullable UIImage *)sepiaImage:(UIImage *)image withIntensity:(CGFloat)intensity;
+ (nullable UIImage *)blurImage:(UIImage *)image withRadius:(CGFloat)radius;
+ (nullable UIImage *)sharpenImage:(UIImage *)image withIntensity:(CGFloat)intensity;
+ (nullable UIImage *)adjustContrastOfImage:(UIImage *)image byAmount:(CGFloat)amount;
+ (nullable UIImage *)detectEdgesInImage:(UIImage *)image withIntensity:(CGFloat)intensity;
+ (nullable UIImage *)reduceNoiseInImage:(UIImage *)image;

#pragma mark - Compression

/// JPEG-compresses the image. Quality is clamped to 0...1.
+ (nullable NSData *)compressImage:(UIImage *)image quality:(CGFloat)quality;

#pragma mark - Async bridge

/// Applies `operation` on a private serial queue and calls back on that
/// queue. `parameter` tunes the filter (radius, intensity, amount);
/// pass 0 to use the operation's default.
+ (void)applyOperation:(LIFImageOperation)operation
               toImage:(UIImage *)image
             parameter:(CGFloat)parameter
            completion:(void (^)(UIImage *_Nullable result, NSError *_Nullable error))completion
    NS_SWIFT_NAME(apply(_:to:parameter:completion:));

@end

NS_ASSUME_NONNULL_END
