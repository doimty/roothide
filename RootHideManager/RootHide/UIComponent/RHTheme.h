#import <UIKit/UIKit.h>
#import "RHGlassKit.h"

NS_ASSUME_NONNULL_BEGIN

@interface RHTheme : NSObject
+ (CGFloat)cardCornerRadius;
+ (CGFloat)cardContentInset;
+ (CGFloat)insetGroupedHorizontalInset;
+ (CGFloat)rowTextInset;
+ (void)applyPageLayoutToTableView:(UITableView *)tableView controller:(UIViewController *)controller;
+ (void)styleSearchBar:(UISearchBar *)searchBar;
+ (UIView *)sectionHeaderWithTitle:(nullable NSString *)title color:(nullable UIColor *)color accessory:(nullable UIView *)accessory;
+ (UIColor *)baseColor;
+ (UIColor *)cardColor;
+ (UIColor *)textColor;
+ (UIColor *)secondaryTextColor;
+ (UIColor *)tertiaryTextColor;
+ (UIColor *)accentColor;
+ (UIColor *)accentFillColor;
+ (UIColor *)onAccentColor;
+ (UIColor *)inputFillColor;
+ (UIColor *)warningColor;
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
+ (void)updateNavigationBarOfController:(UIViewController *)controller scrollView:(UIScrollView *)scrollView;
@end

@interface RHBackdropView : UIView
@end

@interface RHPageSubtitleView : UIView
- (instancetype)initWithSymbol:(NSString *)symbol;
@property (nonatomic, strong, readonly) UILabel *textLabel;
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
- (void)setLeadingIconSize:(CGFloat)size leading:(CGFloat)leading cornerRadius:(CGFloat)cornerRadius;
@end

@interface RHRingView : UIView
@property (nonatomic, strong, readonly) UILabel *valueLabel;
@property (nonatomic, strong, readonly) UILabel *unitLabel;
@end

@interface RHFloatingTabBarController : UITabBarController
@end

NS_ASSUME_NONNULL_END
