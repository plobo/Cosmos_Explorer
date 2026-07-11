//
//  LIFHistogram.m
//  LegacyImageFramework
//

#import "LIFHistogram.h"

@interface LIFHistogram ()
@property (nonatomic, readwrite) NSArray<NSNumber *> *red;
@property (nonatomic, readwrite) NSArray<NSNumber *> *green;
@property (nonatomic, readwrite) NSArray<NSNumber *> *blue;
@property (nonatomic, readwrite) NSArray<NSNumber *> *luminance;
@property (nonatomic, readwrite) NSUInteger pixelCount;
@end

@implementation LIFHistogram

+ (instancetype)histogramForImage:(UIImage *)image {
    CGImageRef cgImage = image.CGImage;
    if (cgImage == NULL) { return nil; }

    // Downsample large images: 256px on the longest edge is plenty for a histogram.
    size_t width = CGImageGetWidth(cgImage);
    size_t height = CGImageGetHeight(cgImage);
    CGFloat maxEdge = (CGFloat)MAX(width, height);
    if (maxEdge > 256.0) {
        CGFloat ratio = 256.0 / maxEdge;
        width = (size_t)(width * ratio);
        height = (size_t)(height * ratio);
    }
    if (width == 0 || height == 0) { return nil; }

    size_t bytesPerRow = width * 4;
    uint8_t *buffer = calloc(height * bytesPerRow, sizeof(uint8_t));
    if (buffer == NULL) { return nil; }

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(buffer, width, height, 8, bytesPerRow,
                                                 colorSpace,
                                                 kCGImageAlphaPremultipliedLast |
                                                     kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    if (context == NULL) {
        free(buffer);
        return nil;
    }

    CGContextDrawImage(context, CGRectMake(0, 0, width, height), cgImage);
    CGContextRelease(context);

    NSUInteger redBins[256] = {0};
    NSUInteger greenBins[256] = {0};
    NSUInteger blueBins[256] = {0};
    NSUInteger lumaBins[256] = {0};

    for (size_t y = 0; y < height; y++) {
        for (size_t x = 0; x < width; x++) {
            const uint8_t *pixel = buffer + y * bytesPerRow + x * 4;
            uint8_t r = pixel[0], g = pixel[1], b = pixel[2];
            redBins[r]++;
            greenBins[g]++;
            blueBins[b]++;
            uint8_t luma = (uint8_t)(0.2126 * r + 0.7152 * g + 0.0722 * b);
            lumaBins[luma]++;
        }
    }
    free(buffer);

    NSMutableArray *red = [NSMutableArray arrayWithCapacity:256];
    NSMutableArray *green = [NSMutableArray arrayWithCapacity:256];
    NSMutableArray *blue = [NSMutableArray arrayWithCapacity:256];
    NSMutableArray *luminance = [NSMutableArray arrayWithCapacity:256];
    for (NSUInteger i = 0; i < 256; i++) {
        [red addObject:@(redBins[i])];
        [green addObject:@(greenBins[i])];
        [blue addObject:@(blueBins[i])];
        [luminance addObject:@(lumaBins[i])];
    }

    LIFHistogram *histogram = [[LIFHistogram alloc] init];
    histogram.red = red;
    histogram.green = green;
    histogram.blue = blue;
    histogram.luminance = luminance;
    histogram.pixelCount = width * height;
    return histogram;
}

@end
