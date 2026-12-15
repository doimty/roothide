#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface RHTheme : NSObject
+ (CGFloat)cardCornerRadius;
+ (CGFloat)cardContentInset;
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
/// CocoaTop-style compact header: bold title on the same row as the bar buttons, no large-title band.
+ (void)applyInlineTitle:(NSString *)title toViewController:(UIViewController *)controller;
+ (void)updateNavigationBarOfController:(UIViewController *)controller scrollView:(UIScrollView *)scrollView;
@end

@interface RHBackdropView : UIView
@end

@interface RHCardView : UIView
@property (nonatomic) CGFloat cornerRadius;
@property (nonatomic, strong, nullable) UIColor *washColor;
@end

/// Inset-grouped cell that rounds its own section corners and draws its own pressed state,
/// so corners survive reuse/reload and no square system highlight shows.
@interface RHGroupedCell : UITableViewCell
@property (nonatomic) BOOL rh_isFirstInSection;
@property (nonatomic) BOOL rh_isLastInSection;
- (void)rh_applyPositionInTableView:(UITableView *)tableView indexPath:(NSIndexPath *)indexPath;
@end

@interface RHListCell : RHGroupedCell
@property (nonatomic, strong, readonly) UIImageView *leadingIconView;
@property (nonatomic, strong, readonly) UILabel *primaryLabel;
@property (nonatomic, strong, readonly) UILabel *secondaryLabel;
@property (nonatomic, strong, readonly) UIView *accessoryContainer;
- (void)setTrailingAccessoryView:(nullable UIView *)view width:(CGFloat)width;
- (void)setMinimumContentHeight:(CGFloat)height;
@end

@interface RHRingView : UIView
@property (nonatomic, strong, readonly) UILabel *valueLabel;
@property (nonatomic, strong, readonly) UILabel *unitLabel;
@end

@interface RHFloatingTabBarController : UITabBarController
@end

NS_ASSUME_NONNULL_END
