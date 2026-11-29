#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSString *path = argc > 1 ? [NSString stringWithUTF8String:argv[1]] : @"AppIcon.png";
        CGFloat side = 1024.0;

        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL
                          pixelsWide:(NSInteger)side
                          pixelsHigh:(NSInteger)side
                       bitsPerSample:8
                     samplesPerPixel:4
                            hasAlpha:YES
                            isPlanar:NO
                      colorSpaceName:NSDeviceRGBColorSpace
                         bytesPerRow:0
                        bitsPerPixel:0];
        if (rep == nil) {
            NSLog(@"Impossibile creare il bitmap");
            return 1;
        }

        NSGraphicsContext *ctx = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:ctx];

        NSRect canvas = NSMakeRect(0, 0, side, side);
        NSGradient *background = [[NSGradient alloc] initWithColors:@[
            [NSColor colorWithSRGBRed:0.09 green:0.33 blue:1.00 alpha:1.0],
            [NSColor colorWithSRGBRed:0.20 green:0.53 blue:1.00 alpha:1.0],
            [NSColor colorWithSRGBRed:0.04 green:0.13 blue:0.42 alpha:1.0]
        ]];
        [background drawInRect:canvas angle:-60];

        NSGradient *glow = [[NSGradient alloc] initWithColors:@[
            [[NSColor whiteColor] colorWithAlphaComponent:0.20],
            [[NSColor whiteColor] colorWithAlphaComponent:0.0]
        ]];
        NSRect glowRect = NSMakeRect(-160, 470, 980, 980);
        [glow drawInBezierPath:[NSBezierPath bezierPathWithOvalInRect:glowRect] angle:90];

        NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
        paragraph.alignment = NSTextAlignmentCenter;

        NSDictionary *titleAttrs = @{
            NSFontAttributeName: [NSFont systemFontOfSize:340 weight:NSFontWeightHeavy],
            NSForegroundColorAttributeName: [NSColor whiteColor],
            NSParagraphStyleAttributeName: paragraph
        };
        NSDictionary *subtitleAttrs = @{
            NSFontAttributeName: [NSFont systemFontOfSize:118 weight:NSFontWeightSemibold],
            NSForegroundColorAttributeName: [[NSColor whiteColor] colorWithAlphaComponent:0.88],
            NSParagraphStyleAttributeName: paragraph
        };

        NSString *title = @"ABT";
        NSString *subtitle = @"wallet";
        NSSize titleSize = [title sizeWithAttributes:titleAttrs];
        NSSize subtitleSize = [subtitle sizeWithAttributes:subtitleAttrs];
        CGFloat gap = 6.0;
        CGFloat total = titleSize.height + gap + subtitleSize.height;
        CGFloat titleY = (side + total) / 2.0 - titleSize.height;

        [title drawInRect:NSMakeRect(0, titleY, side, titleSize.height) withAttributes:titleAttrs];
        [subtitle drawInRect:NSMakeRect(0, titleY - gap - subtitleSize.height, side, subtitleSize.height)
              withAttributes:subtitleAttrs];

        [ctx flushGraphics];
        [NSGraphicsContext restoreGraphicsState];

        NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        if (![png writeToFile:path atomically:YES]) {
            NSLog(@"Impossibile scrivere %@", path);
            return 1;
        }
        printf("Icona scritta: %s (%.0fx%.0f)\n", [path UTF8String], side, side);
    }
    return 0;
}
