//
//  LIFImageProcessor.m
//  LegacyImageFramework
//

#import "LIFImageProcessor.h"
#import <CoreImage/CoreImage.h>

NSErrorDomain const LIFImageProcessorErrorDomain = @"com.cosmosexplorer.LegacyImageFramework";

@implementation LIFImageProcessor

#pragma mark - Shared context / queue

+ (CIContext *)sharedContext {
    static CIContext *context;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        context = [CIContext contextWithOptions:@{kCIContextUseSoftwareRenderer : @NO}];
    });
    return context;
}

+ (dispatch_queue_t)processingQueue {
    static dispatch_queue_t queue;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.cosmosexplorer.legacyimageframework.processing",
                                      DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

#pragma mark - Geometry

+ (UIImage *)resizeImage:(UIImage *)image toSize:(CGSize)size {
    if (size.width <= 0 || size.height <= 0) { return nil; }
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = image.scale;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *_Nonnull context) {
        [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    }];
}

+ (UIImage *)cropImage:(UIImage *)image toRect:(CGRect)rect {
    CGImageRef cgImage = image.CGImage;
    if (cgImage == NULL) { return nil; }
    CGFloat scale = image.scale;
    CGRect scaledRect = CGRectMake(rect.origin.x * scale,
                                   rect.origin.y * scale,
                                   rect.size.width * scale,
                                   rect.size.height * scale);
    CGImageRef cropped = CGImageCreateWithImageInRect(cgImage, scaledRect);
    if (cropped == NULL) { return nil; }
    UIImage *result = [UIImage imageWithCGImage:cropped
                                          scale:scale
                                    orientation:image.imageOrientation];
    CGImageRelease(cropped);
    return result;
}

+ (UIImage *)rotateImage:(UIImage *)image byDegrees:(CGFloat)degrees {
    CGFloat radians = degrees * M_PI / 180.0;
    CGRect bounds = CGRectMake(0, 0, image.size.width, image.size.height);
    CGRect rotated = CGRectApplyAffineTransform(bounds, CGAffineTransformMakeRotation(radians));
    CGSize newSize = CGSizeMake(ceil(rotated.size.width), ceil(rotated.size.height));

    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = image.scale;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:newSize format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *_Nonnull context) {
        CGContextRef ctx = context.CGContext;
        CGContextTranslateCTM(ctx, newSize.width / 2.0, newSize.height / 2.0);
        CGContextRotateCTM(ctx, radians);
        [image drawInRect:CGRectMake(-image.size.width / 2.0,
                                     -image.size.height / 2.0,
                                     image.size.width,
                                     image.size.height)];
    }];
}

#pragma mark - Core Image helpers

+ (UIImage *)applyFilterNamed:(NSString *)name
                      toImage:(UIImage *)image
                   parameters:(NSDictionary<NSString *, id> *)parameters {
    CIImage *input = [CIImage imageWithCGImage:image.CGImage];
    if (input == nil) { return nil; }

    CIFilter *filter = [CIFilter filterWithName:name];
    if (filter == nil) { return nil; }
    [filter setValue:input forKey:kCIInputImageKey];
    for (NSString *key in parameters) {
        [filter setValue:parameters[key] forKey:key];
    }

    CIImage *output = filter.outputImage;
    if (output == nil) { return nil; }

    // Blur and edge filters expand the extent; clamp back to the original.
    CGRect extent = CGRectIsInfinite(output.extent) ? input.extent : output.extent;
    if (!CGRectContainsRect(input.extent, extent)) {
        extent = input.extent;
    }

    CGImageRef rendered = [[self sharedContext] createCGImage:output fromRect:extent];
    if (rendered == NULL) { return nil; }
    UIImage *result = [UIImage imageWithCGImage:rendered
                                          scale:image.scale
                                    orientation:image.imageOrientation];
    CGImageRelease(rendered);
    return result;
}

#pragma mark - Filters

+ (UIImage *)grayscaleImage:(UIImage *)image {
    return [self applyFilterNamed:@"CIColorControls"
                          toImage:image
                       parameters:@{kCIInputSaturationKey : @0.0}];
}

+ (UIImage *)sepiaImage:(UIImage *)image withIntensity:(CGFloat)intensity {
    CGFloat value = intensity > 0 ? MIN(intensity, 1.0) : 0.8;
    return [self applyFilterNamed:@"CISepiaTone"
                          toImage:image
                       parameters:@{kCIInputIntensityKey : @(value)}];
}

+ (UIImage *)blurImage:(UIImage *)image withRadius:(CGFloat)radius {
    CGFloat value = radius > 0 ? radius : 8.0;
    return [self applyFilterNamed:@"CIGaussianBlur"
                          toImage:image
                       parameters:@{kCIInputRadiusKey : @(value)}];
}

+ (UIImage *)sharpenImage:(UIImage *)image withIntensity:(CGFloat)intensity {
    CGFloat value = intensity > 0 ? intensity : 0.6;
    return [self applyFilterNamed:@"CISharpenLuminance"
                          toImage:image
                       parameters:@{kCIInputSharpnessKey : @(value)}];
}

+ (UIImage *)adjustContrastOfImage:(UIImage *)image byAmount:(CGFloat)amount {
    CGFloat value = amount > 0 ? amount : 1.25;
    return [self applyFilterNamed:@"CIColorControls"
                          toImage:image
                       parameters:@{kCIInputContrastKey : @(value)}];
}

+ (UIImage *)detectEdgesInImage:(UIImage *)image withIntensity:(CGFloat)intensity {
    CGFloat value = intensity > 0 ? intensity : 4.0;
    return [self applyFilterNamed:@"CIEdges"
                          toImage:image
                       parameters:@{kCIInputIntensityKey : @(value)}];
}

+ (UIImage *)reduceNoiseInImage:(UIImage *)image {
    return [self applyFilterNamed:@"CINoiseReduction"
                          toImage:image
                       parameters:@{@"inputNoiseLevel" : @0.04,
                                    kCIInputSharpnessKey : @0.4}];
}

#pragma mark - Compression

+ (NSData *)compressImage:(UIImage *)image quality:(CGFloat)quality {
    CGFloat clamped = MAX(0.0, MIN(quality, 1.0));
    return UIImageJPEGRepresentation(image, clamped);
}

#pragma mark - Async bridge

+ (void)applyOperation:(LIFImageOperation)operation
               toImage:(UIImage *)image
             parameter:(CGFloat)parameter
            completion:(void (^)(UIImage *_Nullable, NSError *_Nullable))completion {
    dispatch_async([self processingQueue], ^{
        UIImage *result = nil;
        switch (operation) {
            case LIFImageOperationGrayscale:
                result = [self grayscaleImage:image];
                break;
            case LIFImageOperationSepia:
                result = [self sepiaImage:image withIntensity:parameter];
                break;
            case LIFImageOperationBlur:
                result = [self blurImage:image withRadius:parameter];
                break;
            case LIFImageOperationSharpen:
                result = [self sharpenImage:image withIntensity:parameter];
                break;
            case LIFImageOperationEdgeDetection:
                result = [self detectEdgesInImage:image withIntensity:parameter];
                break;
            case LIFImageOperationContrast:
                result = [self adjustContrastOfImage:image byAmount:parameter];
                break;
            case LIFImageOperationNoiseReduction:
                result = [self reduceNoiseInImage:image];
                break;
        }
        if (result != nil) {
            completion(result, nil);
        } else {
            NSError *error = [NSError errorWithDomain:LIFImageProcessorErrorDomain
                                                 code:LIFImageProcessorErrorRenderFailed
                                             userInfo:@{NSLocalizedDescriptionKey :
                                                            @"Image processing failed."}];
            completion(nil, error);
        }
    });
}

@end
