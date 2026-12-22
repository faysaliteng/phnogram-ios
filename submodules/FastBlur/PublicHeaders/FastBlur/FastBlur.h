#ifndef Phnogram_FastBlur_h
#define Phnogram_FastBlur_h

#import <Foundation/Foundation.h>

#import <FastBlur/ApplyScreenshotEffect.h>

void imageFastBlur(int imageWidth, int imageHeight, int imageStride, void * _Nonnull pixels);
void phnogramFastBlurMore(int imageWidth, int imageHeight, int imageStride, void * _Nonnull pixels);
void stickerThumbnailAlphaBlur(int imageWidth, int imageHeight, int imageStride, void * _Nonnull pixels);
void phnogramBrightenImage(int imageWidth, int imageHeight, int imageStride, void * _Nonnull pixels);

#endif
