#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface RHTheme : NSObject
+ (CGFloat)cardCornerRadius;
+ (CGFloat)insetGroupedHorizontalInset;
+ (UIColor *)baseColor;
+ (UIColor *)cardColor;
+ (UIColor *)textColor;
+ (UIColor *)secondaryTextColor;
+ (UIColor *)tertiaryTextColor;
+ (UIColor *)accentColor;
+ (UIColor *)accentFillColor;
+ (UIColor *)warningColor;
+ (UIColor *)warningWashColor;
+ (UIColor *)dangerColor;
+ (UIColor *)okColor;
+ (UIColor *)separatorColor;
+ (UIColor *)fieldColor;
+ (UIColor *)edgeTopColor;
+ (UIColor *)edgeBottomColor;
+ (NSArray<UIColor *> *)rainbowColors;
+ (UIFont *)fontOfSize:(CGFloat)size weight:(UIFontWeight)weight textStyle:(UIFontTextStyle)textStyle;
+ (UIImage *)tileImageWithSymbol:(NSString *)symbol color:(UIColor *)color size:(CGFloat)size;
+ (void)installAppearanceOnWindow:(UIWindow *)window;
@end

@interface RHBackdropView : UIView
@end

@interface RHCardView : UIView
@property (nonatomic) CGFloat cornerRadius;
@property (nonatomic, strong, nullable) UIColor *washColor;
@end

@interface RHRingView : UIView
@property (nonatomic, strong, readonly) UILabel *valueLabel;
@property (nonatomic, strong, readonly) UILabel *unitLabel;
@end

@interface RHFloatingTabBarController : UITabBarController
@end

NS_ASSUME_NONNULL_END
