#pragma once
#import <CoreGraphics/CoreGraphics.h>
#import <CoreText/CoreText.h>
#include "scene.hpp"
// Draw a grayscale atlas with local system typefaces. It acts as a paint
// mask inside the metal/concrete shaders, not a flat overlay on the image.
constexpr int AW=4096,AH=4096,CW=1024,CH=256;
vector<uint8_t> typography(){
 vector<uint8_t> pixels(AW*AH,0);
 CGColorSpaceRef space=CGColorSpaceCreateDeviceGray();
 CGContextRef c=CGBitmapContextCreate(pixels.data(),AW,AH,8,AW,space,kCGImageAlphaNone);
 CGContextSetGrayFillColor(c,1,1);
 CGContextSetGrayStrokeColor(c,1,1);
 auto text=[&](NSString *word,float x,float y,float w,float h,NSString *face=@"DINCondensed-Bold"){
    CTFontRef f=CTFontCreateWithName((__bridge CFStringRef)face,172,nil);
    NSDictionary *attrs=@{(__bridge NSString*)kCTFontAttributeName:(__bridge id)f,(__bridge NSString*)kCTForegroundColorFromContextAttributeName:@YES};
    NSAttributedString *str=[[NSAttributedString alloc] initWithString:word attributes:attrs];
    CTLineRef line=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)str);
    CGContextSaveGState(c);
    CGContextSetTextMatrix(c,CGAffineTransformIdentity);
    CGContextSetTextPosition(c,0,0);
    CGRect r=CTLineGetBoundsWithOptions(line,kCTLineBoundsUseGlyphPathBounds);
    CGContextTranslateCTM(c,x,y);
    CGContextScaleCTM(c,w/max((CGFloat)1,r.size.width),h/max((CGFloat)1,r.size.height));
    CGContextSetTextPosition(c,-r.origin.x,-r.origin.y);
    CTLineDraw(line,c);
    CGContextRestoreGState(c);
    CFRelease(line);CFRelease(f);
 };
 auto words=labels();
 if(words.count>64){fprintf(stderr,"Atlas holds at most 64 labels.\n");exit(2);}
 for(int i=0;i<(int)words.count;i++){
    CGContextSaveGState(c);
    CGContextTranslateCTM(c,(i%4)*CW,AH-(1+i/4)*CH);
    if(words[i].length)text(words[i],20,12,984,232,@"PingFangSC-Semibold");
    CGContextRestoreGState(c);
 }
 CGContextRelease(c);CGColorSpaceRelease(space);
 return pixels;
}
