#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, RHGlassLevel) {
    RHGlassLevelCard,
    RHGlassLevelFloating,
    RHGlassLevelElevated,
    RHGlassLevelLight
};

/// Four-tier glass surface (ios-glass-ui): card / floating / elevated / light.
/// cornerRadius < 0 draws a capsule. Subviews go into contentView.
@interface RHGlassView : UIView
- (instancetype)initWithLevel:(RHGlassLevel)level;
@property (nonatomic) RHGlassLevel level;
@property (nonatomic) CGFloat cornerRadius;
@property (nonatomic, strong, readonly) UIView *contentView;
@end

typedef NS_ENUM(NSInteger, RHGlassActionStyle) {
    RHGlassActionStyleDefault,
    RHGlassActionStyleCancel,
    RHGlassActionStyleDestructive
};

@interface RHGlassAction : NSObject
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly, nullable) NSString *symbol;
@property (nonatomic, readonly) RHGlassActionStyle style;
@property (nonatomic, copy, readonly, nullable) void (^handler)(void);
+ (instancetype)actionWithTitle:(NSString *)title style:(RHGlassActionStyle)style handler:(nullable void (^)(void))handler;
+ (instancetype)actionWithTitle:(NSString *)title symbol:(nullable NSString *)symbol style:(RHGlassActionStyle)style handler:(nullable void (^)(void))handler;
@end

/// Self-drawn glass menu anchored to a view (replaces UIMenu / context menus).
@interface RHGlassMenu : NSObject
+ (void)showActions:(NSArray<RHGlassAction *> *)actions
              title:(nullable NSString *)title
           subtitle:(nullable NSString *)subtitle
           fromView:(UIView *)sourceView;
+ (void)showActions:(NSArray<RHGlassAction *> *)actions
              title:(nullable NSString *)title
           subtitle:(nullable NSString *)subtitle
           fromView:(UIView *)sourceView
         sourceRect:(CGRect)sourceRect;
@end

/// Self-drawn centered alert, bottom confirm sheet and progress box (replaces UIAlertController).
@interface RHGlassDialog : NSObject
+ (void)showAlertWithTitle:(nullable NSString *)title message:(nullable NSString *)message actions:(NSArray<RHGlassAction *> *)actions;
+ (void)showConfirmWithTitle:(nullable NSString *)title message:(nullable NSString *)message actions:(NSArray<RHGlassAction *> *)actions;
+ (RHGlassDialog *)showProgressWithTitle:(NSString *)title;
@property (nonatomic, copy, nullable) NSString *title;
- (void)dismissWithCompletion:(nullable void (^)(void))completion;
@end

@interface RHGlassToast : NSObject
+ (void)show:(NSString *)text;
@end

NS_ASSUME_NONNULL_END
