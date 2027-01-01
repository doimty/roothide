#import "RHGlassKit.h"
#import "RHTheme.h"
#import <objc/message.h>

static UIColor *RHGKDynamic(UIColor *light, UIColor *dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return traits.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
    }];
}

static UIColor *RHGKWhite(CGFloat alpha) {
    return [UIColor colorWithWhite:1 alpha:alpha];
}

static BOOL RHGKIsDark(UITraitCollection *traits) {
    return traits.userInterfaceStyle == UIUserInterfaceStyleDark;
}

static BOOL RHGKPrefersSolid(void) {
    return UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled();
}

static BOOL RHGKReduceMotion(void) {
    return UIAccessibilityIsReduceMotionEnabled();
}

static UIColor *RHGKDestructiveColor(void) {
    return [UIColor colorWithRed:255 / 255.0 green:107 / 255.0 blue:99 / 255.0 alpha:1];
}

static UIWindow *RHGKKeyWindow(void) {
    UIWindow *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) return window;
            if (!fallback && !window.hidden) fallback = window;
        }
    }
    return fallback;
}

static UIVisualEffect *RHGKSystemGlassEffect(BOOL interactive) {
    if (@available(iOS 26.0, *)) {
        Class glassClass = NSClassFromString(@"UIGlassEffect");
        SEL selector = NSSelectorFromString(@"effectWithStyle:");
        if (!glassClass || ![glassClass respondsToSelector:selector]) return nil;
        UIVisualEffect *effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, selector, 0);
        SEL interactiveSelector = NSSelectorFromString(@"setInteractive:");
        if (interactive && [effect respondsToSelector:interactiveSelector]) ((void (*)(id, SEL, BOOL))objc_msgSend)(effect, interactiveSelector, YES);
        return effect;
    }
    return nil;
}

#pragma mark - RHGlassView

@interface RHGlassView ()
@property (nonatomic, strong) UIView *clipView;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) CALayer *fillLayer;
@property (nonatomic, strong) CAGradientLayer *sheenLayer;
@property (nonatomic, strong) CAGradientLayer *strokeLayer;
@property (nonatomic, strong) CAShapeLayer *strokeMask;
@property (nonatomic, strong, readwrite) UIView *contentView;
@property (nonatomic) BOOL usesSystemGlass;
@end

@implementation RHGlassView

- (instancetype)initWithLevel:(RHGlassLevel)level {
    if ((self = [super initWithFrame:CGRectZero])) {
        _level = level;
        _cornerRadius = 26;
        self.backgroundColor = UIColor.clearColor;
        self.layer.shadowColor = UIColor.blackColor.CGColor;

        _clipView = [[UIView alloc] initWithFrame:self.bounds];
        _clipView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _clipView.clipsToBounds = YES;
        _clipView.userInteractionEnabled = YES;
        _clipView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_clipView];

        _fillLayer = [CALayer layer];
        _sheenLayer = [CAGradientLayer layer];
        _sheenLayer.startPoint = CGPointMake(0.5, 0);
        _sheenLayer.endPoint = CGPointMake(0.5, 1);
        _strokeLayer = [CAGradientLayer layer];
        _strokeLayer.startPoint = CGPointMake(0.5, 0);
        _strokeLayer.endPoint = CGPointMake(0.5, 1);
        _strokeMask = [CAShapeLayer layer];
        _strokeMask.fillColor = UIColor.clearColor.CGColor;
        _strokeMask.strokeColor = UIColor.blackColor.CGColor;
        _strokeMask.lineWidth = 0.6;
        _strokeLayer.mask = _strokeMask;

        _contentView = [[UIView alloc] initWithFrame:self.bounds];
        _contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _contentView.backgroundColor = UIColor.clearColor;

        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(accessibilityChanged) name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(accessibilityChanged) name:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil];
        [self rebuild];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    return [self initWithLevel:RHGlassLevelCard];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    return [self initWithLevel:RHGlassLevelCard];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)accessibilityChanged {
    dispatch_async(dispatch_get_main_queue(), ^{ [self rebuild]; });
}

- (void)setLevel:(RHGlassLevel)level {
    if (_level == level) return;
    _level = level;
    [self rebuild];
}

- (void)setCornerRadius:(CGFloat)cornerRadius {
    if (_cornerRadius == cornerRadius) return;
    _cornerRadius = cornerRadius;
    [self setNeedsLayout];
}

- (BOOL)wantsBlur {
    return !RHGKPrefersSolid() && (self.level == RHGlassLevelFloating || self.level == RHGlassLevelElevated);
}

- (void)rebuild {
    [self.blurView removeFromSuperview];
    self.blurView = nil;
    [self.fillLayer removeFromSuperlayer];
    [self.sheenLayer removeFromSuperlayer];
    [self.strokeLayer removeFromSuperlayer];
    [self.contentView removeFromSuperview];
    self.usesSystemGlass = NO;

    if (self.wantsBlur) {
        UIVisualEffect *effect = RHGKSystemGlassEffect(NO);
        self.usesSystemGlass = effect != nil;
        if (!effect) effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:effect];
        blur.frame = self.clipView.bounds;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blur.userInteractionEnabled = NO;
        self.blurView = blur;
        [self.clipView addSubview:blur];
    }
    [self.clipView.layer addSublayer:self.fillLayer];
    [self.clipView.layer addSublayer:self.sheenLayer];
    [self.clipView.layer addSublayer:self.strokeLayer];
    [self.clipView addSubview:self.contentView];
    [self restyle];
    [self setNeedsLayout];
}

- (void)restyle {
    BOOL dark = RHGKIsDark(self.traitCollection);
    BOOL solid = RHGKPrefersSolid();
    UIColor *fill = UIColor.clearColor;
    NSArray *sheen = nil;
    NSArray *stroke = nil;
    CGFloat shadowOpacity = 0, shadowRadius = 0, shadowY = 0;

    if (solid) {
        fill = [UIColor.secondarySystemGroupedBackgroundColor resolvedColorWithTraitCollection:self.traitCollection];
        UIColor *line = [[UIColor.labelColor resolvedColorWithTraitCollection:self.traitCollection] colorWithAlphaComponent:0.30];
        stroke = @[(id)line.CGColor, (id)line.CGColor];
    } else if (self.usesSystemGlass) {
        if (self.level == RHGlassLevelElevated) { shadowOpacity = 0.18; shadowRadius = 24; shadowY = 12; }
    } else {
        switch (self.level) {
            case RHGlassLevelCard:
                fill = RHGKWhite(dark ? 0.05 : 0.28);
                sheen = @[(id)RHGKWhite(dark ? 0.06 : 0.32).CGColor, (id)RHGKWhite(dark ? 0.02 : 0.12).CGColor];
                break;
            case RHGlassLevelFloating:
                sheen = @[(id)RHGKWhite(dark ? 0.10 : 0.45).CGColor, (id)RHGKWhite(dark ? 0.03 : 0.18).CGColor];
                shadowOpacity = dark ? 0.22 : 0.10; shadowRadius = 14; shadowY = 8;
                break;
            case RHGlassLevelElevated:
                sheen = @[(id)RHGKWhite(dark ? 0.06 : 0.32).CGColor, (id)RHGKWhite(dark ? 0.02 : 0.12).CGColor];
                shadowOpacity = dark ? 0.40 : 0.18; shadowRadius = 24; shadowY = 12;
                break;
            case RHGlassLevelLight:
                fill = RHGKWhite(dark ? 0.10 : 0.55);
                break;
        }
        if (self.level == RHGlassLevelLight) {
            UIColor *line = RHGKWhite(dark ? 0.22 : 0.80);
            stroke = @[(id)line.CGColor, (id)line.CGColor];
        } else {
            stroke = @[(id)RHGKWhite(dark ? 0.30 : 0.85).CGColor, (id)RHGKWhite(dark ? 0.06 : 0.30).CGColor];
        }
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.fillLayer.backgroundColor = fill.CGColor;
    self.sheenLayer.hidden = sheen == nil;
    if (sheen) self.sheenLayer.colors = sheen;
    self.strokeLayer.hidden = stroke == nil;
    if (stroke) self.strokeLayer.colors = stroke;
    self.layer.shadowOpacity = shadowOpacity;
    self.layer.shadowRadius = shadowRadius;
    self.layer.shadowOffset = CGSizeMake(0, shadowY);
    [CATransaction commit];
}

- (CGFloat)resolvedRadius {
    return self.cornerRadius < 0 ? CGRectGetHeight(self.bounds) / 2 : self.cornerRadius;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = [self resolvedRadius];
    self.clipView.frame = self.bounds;
    self.clipView.layer.cornerRadius = radius;
    if (self.blurView) {
        self.blurView.frame = self.clipView.bounds;
        self.blurView.layer.cornerRadius = radius;
        self.blurView.layer.cornerCurve = kCACornerCurveContinuous;
        self.blurView.clipsToBounds = YES;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.fillLayer.frame = self.bounds;
    self.sheenLayer.frame = self.bounds;
    self.strokeLayer.frame = self.bounds;
    self.strokeMask.frame = self.bounds;
    self.strokeMask.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.3, 0.3) cornerRadius:MAX(0, radius - 0.3)].CGPath;
    if (self.layer.shadowOpacity > 0) self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
    [CATransaction commit];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) [self restyle];
}

@end

#pragma mark - RHGlassAction

@interface RHGlassAction ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite, nullable) NSString *symbol;
@property (nonatomic, readwrite) RHGlassActionStyle style;
@property (nonatomic, copy, readwrite, nullable) void (^handler)(void);
@end

@implementation RHGlassAction
+ (instancetype)actionWithTitle:(NSString *)title style:(RHGlassActionStyle)style handler:(void (^)(void))handler {
    return [self actionWithTitle:title symbol:nil style:style handler:handler];
}
+ (instancetype)actionWithTitle:(NSString *)title symbol:(NSString *)symbol style:(RHGlassActionStyle)style handler:(void (^)(void))handler {
    RHGlassAction *action = [self new];
    action.title = title ?: @"";
    action.symbol = symbol;
    action.style = style;
    action.handler = handler;
    return action;
}
@end

#pragma mark - Overlay host

@interface RHGlassOverlay : UIView
@property (nonatomic, strong) UIControl *dimView;
@property (nonatomic, copy, nullable) void (^onDimTap)(void);
@end

@implementation RHGlassOverlay
- (instancetype)initWithDimAlpha:(CGFloat)alpha {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.backgroundColor = UIColor.clearColor;
        _dimView = [UIControl new];
        _dimView.backgroundColor = [UIColor colorWithWhite:0 alpha:alpha];
        _dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_dimView addTarget:self action:@selector(dimTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_dimView];
    }
    return self;
}
- (void)dimTapped {
    if (self.onDimTap) self.onDimTap();
}
- (BOOL)attachToKeyWindow {
    UIWindow *window = RHGKKeyWindow();
    if (!window) return NO;
    self.frame = window.bounds;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.dimView.frame = self.bounds;
    self.tintColor = RHTheme.accentColor;
    [window addSubview:self];
    [window endEditing:YES];
    return YES;
}
@end

#pragma mark - Buttons and rows

@interface RHGlassCapsuleButton : UIControl
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) RHGlassAction *action;
@end

@implementation RHGlassCapsuleButton
- (instancetype)initWithAction:(RHGlassAction *)action height:(CGFloat)height {
    if ((self = [super initWithFrame:CGRectZero])) {
        _action = action;
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.cornerRadius = height / 2;
        [self.heightAnchor constraintEqualToConstant:height].active = YES;
        [self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
        self.backgroundColor = RHGKDynamic([UIColor colorWithWhite:0 alpha:0.07], [UIColor colorWithWhite:1 alpha:0.12]);
        _titleLabel = [UILabel new];
        _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleLabel.text = action.title;
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.adjustsFontForContentSizeCategory = YES;
        _titleLabel.adjustsFontSizeToFitWidth = YES;
        _titleLabel.minimumScaleFactor = 0.75;
        switch (action.style) {
            case RHGlassActionStyleCancel:
                _titleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
                _titleLabel.textColor = UIColor.labelColor;
                break;
            case RHGlassActionStyleDestructive:
                _titleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleBody];
                _titleLabel.textColor = RHGKDestructiveColor();
                break;
            default:
                _titleLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleBody];
                _titleLabel.textColor = RHTheme.accentColor;
                break;
        }
        [self addSubview:_titleLabel];
        [NSLayoutConstraint activateConstraints:@[
            [self.heightAnchor constraintGreaterThanOrEqualToConstant:height],
            [_titleLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:12],
            [_titleLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12],
            [_titleLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_titleLabel.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor constant:6],
            [_titleLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-6]
        ]];
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = action.title;
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    void (^change)(void) = ^{
        self.alpha = highlighted ? 0.7 : 1;
        self.transform = highlighted && !RHGKReduceMotion() ? CGAffineTransformMakeScale(0.96, 0.96) : CGAffineTransformIdentity;
    };
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:change completion:nil];
}
@end

@interface RHGlassMenuRow : UIControl
@property (nonatomic, strong) RHGlassAction *action;
@property (nonatomic, strong) UIView *highlightView;
@end

@implementation RHGlassMenuRow
- (instancetype)initWithAction:(RHGlassAction *)action {
    if ((self = [super initWithFrame:CGRectZero])) {
        _action = action;
        self.translatesAutoresizingMaskIntoConstraints = NO;
        UIColor *color = action.style == RHGlassActionStyleDestructive ? RHGKDestructiveColor() : UIColor.labelColor;

        _highlightView = [UIView new];
        _highlightView.translatesAutoresizingMaskIntoConstraints = NO;
        _highlightView.userInteractionEnabled = NO;
        _highlightView.backgroundColor = RHGKDynamic([UIColor colorWithWhite:0 alpha:0.08], [UIColor colorWithWhite:1 alpha:0.14]);
        _highlightView.layer.cornerRadius = 18;
        _highlightView.layer.cornerCurve = kCACornerCurveContinuous;
        _highlightView.alpha = 0;
        [self addSubview:_highlightView];

        UIImageView *icon = [UIImageView new];
        icon.translatesAutoresizingMaskIntoConstraints = NO;
        icon.contentMode = UIViewContentModeCenter;
        icon.tintColor = action.style == RHGlassActionStyleDestructive ? color : RHTheme.accentColor;
        if (action.symbol.length) {
            UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithTextStyle:UIFontTextStyleBody scale:UIImageSymbolScaleMedium];
            icon.image = [UIImage systemImageNamed:action.symbol withConfiguration:configuration];
        }
        [self addSubview:icon];

        UILabel *label = [UILabel new];
        label.translatesAutoresizingMaskIntoConstraints = NO;
        label.text = action.title;
        label.textColor = color;
        label.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
        label.adjustsFontForContentSizeCategory = YES;
        label.numberOfLines = 2;
        [self addSubview:label];

        [NSLayoutConstraint activateConstraints:@[
            [self.heightAnchor constraintGreaterThanOrEqualToConstant:46],
            [_highlightView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8],
            [_highlightView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-8],
            [_highlightView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_highlightView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [icon.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:22],
            [icon.widthAnchor constraintEqualToConstant:22],
            [icon.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [label.leadingAnchor constraintEqualToAnchor:icon.trailingAnchor constant:14],
            [label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-22],
            [label.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [label.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor constant:10],
            [label.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor constant:-10]
        ]];
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = action.title;
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.highlightView.alpha = highlighted ? 1 : 0;
}
@end

static UILabel *RHGKLabel(NSString *text, UIFont *font, UIColor *color, NSTextAlignment alignment) {
    UILabel *label = [UILabel new];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.textAlignment = alignment;
    label.numberOfLines = 0;
    label.adjustsFontForContentSizeCategory = YES;
    return label;
}

static UIView *RHGKSeparator(void) {
    UIView *line = [UIView new];
    line.translatesAutoresizingMaskIntoConstraints = NO;
    line.backgroundColor = UIColor.separatorColor;
    [line.heightAnchor constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale].active = YES;
    return line;
}

#pragma mark - RHGlassMenu

@interface RHGlassMenu ()
@property (nonatomic, strong) RHGlassOverlay *overlay;
@property (nonatomic, strong) RHGlassView *panel;
@property (nonatomic) BOOL closing;
@end

static NSMutableSet<RHGlassMenu *> *RHGKLiveMenus(void) {
    static NSMutableSet *set;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ set = [NSMutableSet set]; });
    return set;
}

@implementation RHGlassMenu

+ (void)showActions:(NSArray<RHGlassAction *> *)actions title:(NSString *)title subtitle:(NSString *)subtitle fromView:(UIView *)sourceView {
    [self showActions:actions title:title subtitle:subtitle fromView:sourceView sourceRect:sourceView.bounds];
}

+ (void)showActions:(NSArray<RHGlassAction *> *)actions title:(NSString *)title subtitle:(NSString *)subtitle fromView:(UIView *)sourceView sourceRect:(CGRect)sourceRect {
    if (actions.count == 0 || !sourceView) return;
    RHGlassMenu *menu = [RHGlassMenu new];
    if ([menu presentActions:actions title:title subtitle:subtitle fromView:sourceView sourceRect:sourceRect]) [RHGKLiveMenus() addObject:menu];
}

- (BOOL)presentActions:(NSArray<RHGlassAction *> *)actions title:(NSString *)title subtitle:(NSString *)subtitle fromView:(UIView *)sourceView sourceRect:(CGRect)sourceRect {
    self.overlay = [[RHGlassOverlay alloc] initWithDimAlpha:0.12];
    if (![self.overlay attachToKeyWindow]) return NO;
    __weak typeof(self) weakSelf = self;
    self.overlay.onDimTap = ^{ [weakSelf close]; };

    self.panel = [[RHGlassView alloc] initWithLevel:RHGlassLevelElevated];
    self.panel.cornerRadius = 30;
    UIStackView *stack = [UIStackView new];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;

    if (title.length || subtitle.length) {
        UIStackView *header = [UIStackView new];
        header.axis = UILayoutConstraintAxisVertical;
        header.spacing = 2;
        header.layoutMarginsRelativeArrangement = YES;
        header.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(6, 22, 8, 22);
        if (title.length) {
            UILabel *titleLabel = RHGKLabel(title, [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleFootnote], UIColor.labelColor, NSTextAlignmentNatural);
            titleLabel.numberOfLines = 2;
            [header addArrangedSubview:titleLabel];
        }
        if (subtitle.length) {
            UILabel *subtitleLabel = RHGKLabel(subtitle, [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleFootnote], RHTheme.secondaryTextColor, NSTextAlignmentNatural);
            subtitleLabel.numberOfLines = 2;
            subtitleLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
            [header addArrangedSubview:subtitleLabel];
        }
        [stack addArrangedSubview:header];
        UIView *separatorHost = [UIView new];
        UIView *separator = RHGKSeparator();
        [separatorHost addSubview:separator];
        [NSLayoutConstraint activateConstraints:@[
            [separator.leadingAnchor constraintEqualToAnchor:separatorHost.leadingAnchor constant:20],
            [separator.trailingAnchor constraintEqualToAnchor:separatorHost.trailingAnchor constant:-20],
            [separator.topAnchor constraintEqualToAnchor:separatorHost.topAnchor constant:6],
            [separator.bottomAnchor constraintEqualToAnchor:separatorHost.bottomAnchor constant:-6]
        ]];
        [stack addArrangedSubview:separatorHost];
    }
    for (RHGlassAction *action in actions) {
        RHGlassMenuRow *row = [[RHGlassMenuRow alloc] initWithAction:action];
        [row addTarget:self action:@selector(rowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:row];
    }
    [self.panel.contentView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.panel.contentView.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:self.panel.contentView.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:self.panel.contentView.topAnchor constant:8],
        [stack.bottomAnchor constraintEqualToAnchor:self.panel.contentView.bottomAnchor constant:-8]
    ]];

    UIView *host = self.overlay;
    [host layoutIfNeeded];
    UIEdgeInsets safe = host.safeAreaInsets;
    CGFloat width = MIN(262, CGRectGetWidth(host.bounds) - 24);
    CGSize fitted = [stack systemLayoutSizeFittingSize:CGSizeMake(width, UILayoutFittingCompressedSize.height) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    CGFloat height = MIN(fitted.height + 16, CGRectGetHeight(host.bounds) - safe.top - safe.bottom - 24);

    CGRect anchor = [sourceView convertRect:sourceRect toView:host];
    BOOL rightSide = CGRectGetMidX(anchor) > CGRectGetMidX(host.bounds);
    CGFloat x = rightSide ? CGRectGetMaxX(anchor) - width : CGRectGetMinX(anchor);
    x = MAX(12 + safe.left, MIN(x, CGRectGetWidth(host.bounds) - safe.right - 12 - width));
    CGFloat below = CGRectGetMaxY(anchor) + 8;
    BOOL downward = below + height <= CGRectGetHeight(host.bounds) - safe.bottom - 12;
    CGFloat y = downward ? below : CGRectGetMinY(anchor) - 8 - height;
    y = MAX(safe.top + 12, MIN(y, CGRectGetHeight(host.bounds) - safe.bottom - 12 - height));

    self.panel.layer.anchorPoint = CGPointMake(rightSide ? 0.9 : 0.1, downward ? 0 : 1);
    self.panel.frame = CGRectMake(x, y, width, height);
    [host addSubview:self.panel];
    [self.panel layoutIfNeeded];

    BOOL reduce = RHGKReduceMotion();
    self.overlay.dimView.alpha = 0;
    self.panel.alpha = 0;
    if (!reduce) self.panel.transform = CGAffineTransformMakeScale(0.6, 0.6);
    [UIView animateWithDuration:reduce ? 0.15 : 0.16 animations:^{ self.overlay.dimView.alpha = 1; }];
    if (reduce) {
        [UIView animateWithDuration:0.15 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{ self.panel.alpha = 1; } completion:nil];
    } else {
        [UIView animateWithDuration:0.46 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
            self.panel.alpha = 1;
            self.panel.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.panel.alpha < 1 && !self.closing) self.panel.alpha = 1;
    });
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.panel);
    return YES;
}

- (void)rowTapped:(RHGlassMenuRow *)row {
    if (self.closing) return;
    self.overlay.userInteractionEnabled = NO;
    void (^handler)(void) = row.action.handler;
    if (handler) handler();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self close]; });
}

- (void)close {
    if (self.closing) return;
    self.closing = YES;
    [UIView animateWithDuration:RHGKReduceMotion() ? 0.15 : 0.16 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.overlay.alpha = 0;
    } completion:^(BOOL finished) {
        [self.overlay removeFromSuperview];
        [RHGKLiveMenus() removeObject:self];
    }];
}

@end

#pragma mark - RHGlassDialog

typedef NS_ENUM(NSInteger, RHGlassDialogKind) {
    RHGlassDialogKindAlert,
    RHGlassDialogKindConfirm,
    RHGlassDialogKindProgress
};

@interface RHGlassDialog ()
@property (nonatomic) RHGlassDialogKind kind;
@property (nonatomic, strong) RHGlassOverlay *overlay;
@property (nonatomic, strong) RHGlassView *panel;
@property (nonatomic, copy) NSArray<RHGlassAction *> *actions;
@property (nonatomic) BOOL closing;
@property (nonatomic) BOOL presented;
@property (nonatomic, copy, nullable) void (^pendingDismiss)(void);
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic) NSInteger attachAttempts;
@end

static NSMutableSet<RHGlassDialog *> *RHGKLiveDialogs(void) {
    static NSMutableSet *set;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ set = [NSMutableSet set]; });
    return set;
}

@implementation RHGlassDialog

+ (void)showAlertWithTitle:(NSString *)title message:(NSString *)message actions:(NSArray<RHGlassAction *> *)actions {
    RHGlassDialog *dialog = [RHGlassDialog new];
    dialog.kind = RHGlassDialogKindAlert;
    dialog.actions = actions.count ? actions : @[[RHGlassAction actionWithTitle:NSLocalizedString(@"Got It", nil) style:RHGlassActionStyleDefault handler:nil]];
    [dialog presentWithTitle:title message:message];
}

+ (void)showConfirmWithTitle:(NSString *)title message:(NSString *)message actions:(NSArray<RHGlassAction *> *)actions {
    RHGlassDialog *dialog = [RHGlassDialog new];
    dialog.kind = RHGlassDialogKindConfirm;
    dialog.actions = actions;
    [dialog presentWithTitle:title message:message];
}

+ (RHGlassDialog *)showProgressWithTitle:(NSString *)title {
    RHGlassDialog *dialog = [RHGlassDialog new];
    dialog.kind = RHGlassDialogKindProgress;
    dialog.actions = @[];
    [dialog presentWithTitle:title message:nil];
    return dialog;
}

- (void)presentWithTitle:(NSString *)title message:(NSString *)message {
    CGFloat dim = self.kind == RHGlassDialogKindProgress ? 0.20 : 0.28;
    self.overlay = [[RHGlassOverlay alloc] initWithDimAlpha:dim];
    [RHGKLiveDialogs() addObject:self];
    if (![self.overlay attachToKeyWindow]) {
        if (self.attachAttempts++ < 50) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                if (!self.closing) [self presentWithTitle:title message:message];
            });
        } else {
            [RHGKLiveDialogs() removeObject:self];
        }
        return;
    }
    __weak typeof(self) weakSelf = self;
    if (self.kind == RHGlassDialogKindConfirm) {
        self.overlay.onDimTap = ^{ [weakSelf dismissRunningCancel]; };
    }

    BOOL confirm = self.kind == RHGlassDialogKindConfirm;
    self.panel = [[RHGlassView alloc] initWithLevel:RHGlassLevelFloating];
    self.panel.cornerRadius = confirm ? 34 : 32;
    self.panel.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *texts = [UIStackView new];
    texts.translatesAutoresizingMaskIntoConstraints = NO;
    texts.axis = UILayoutConstraintAxisVertical;
    texts.spacing = 6;
    texts.layoutMarginsRelativeArrangement = YES;
    texts.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, confirm ? 8 : 6, 0, confirm ? 8 : 6);
    _title = [title copy];
    if (title.length || self.kind == RHGlassDialogKindProgress) {
        self.titleLabel = RHGKLabel(title ?: @"", [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline], UIColor.labelColor, NSTextAlignmentCenter);
        [texts addArrangedSubview:self.titleLabel];
    }
    if (message.length) [texts addArrangedSubview:RHGKLabel(message, [RHTheme fontOfSize:15 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline], RHTheme.secondaryTextColor, NSTextAlignmentCenter)];

    UIStackView *content = [UIStackView new];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = confirm ? 14 : 18;

    if (self.kind == RHGlassDialogKindProgress) {
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        spinner.color = RHTheme.secondaryTextColor;
        [spinner startAnimating];
        content.spacing = 12;
        [content addArrangedSubview:spinner];
    }
    if (texts.arrangedSubviews.count) [content addArrangedSubview:texts];

    if (self.actions.count) {
        UIStackView *buttons = [UIStackView new];
        BOOL horizontal = !confirm && self.actions.count == 2;
        buttons.axis = horizontal ? UILayoutConstraintAxisHorizontal : UILayoutConstraintAxisVertical;
        buttons.distribution = UIStackViewDistributionFillEqually;
        buttons.spacing = horizontal ? 10 : 8;
        for (RHGlassAction *action in self.actions) {
            RHGlassCapsuleButton *button = [[RHGlassCapsuleButton alloc] initWithAction:action height:confirm ? 50 : 48];
            if (confirm) button.backgroundColor = RHGKDynamic([UIColor colorWithWhite:0 alpha:0.07], [UIColor colorWithWhite:1 alpha:0.12]);
            [button addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
            [buttons addArrangedSubview:button];
        }
        [content addArrangedSubview:buttons];
    }
    [self.panel.contentView addSubview:content];

    UIEdgeInsets padding = confirm ? UIEdgeInsetsMake(16, 16, 16, 16) : (self.kind == RHGlassDialogKindProgress ? UIEdgeInsetsMake(22, 24, 20, 24) : UIEdgeInsetsMake(24, 20, 16, 20));
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintEqualToAnchor:self.panel.contentView.leadingAnchor constant:padding.left],
        [content.trailingAnchor constraintEqualToAnchor:self.panel.contentView.trailingAnchor constant:-padding.right],
        [content.topAnchor constraintEqualToAnchor:self.panel.contentView.topAnchor constant:padding.top],
        [content.bottomAnchor constraintEqualToAnchor:self.panel.contentView.bottomAnchor constant:-padding.bottom]
    ]];

    UIView *host = self.overlay;
    [host addSubview:self.panel];
    UILayoutGuide *safe = host.safeAreaLayoutGuide;
    NSMutableArray *constraints = [NSMutableArray array];
    CGFloat maxWidth = confirm ? 500 : (self.kind == RHGlassDialogKindProgress ? 220 : 300);
    NSLayoutConstraint *preferred = [self.panel.widthAnchor constraintEqualToConstant:maxWidth];
    preferred.priority = UILayoutPriorityDefaultHigh;
    [constraints addObjectsFromArray:@[
        [self.panel.centerXAnchor constraintEqualToAnchor:host.centerXAnchor],
        [self.panel.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor constant:confirm ? -20 : -48],
        preferred,
        [self.panel.topAnchor constraintGreaterThanOrEqualToAnchor:safe.topAnchor constant:12]
    ]];
    NSLayoutConstraint *compact = [self.panel.heightAnchor constraintEqualToConstant:0];
    compact.priority = UILayoutPriorityFittingSizeLevel;
    [constraints addObject:compact];
    if (self.kind == RHGlassDialogKindProgress) [constraints addObject:[self.panel.widthAnchor constraintGreaterThanOrEqualToConstant:160]];
    if (confirm) [constraints addObject:[self.panel.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8]];
    else [constraints addObject:[self.panel.centerYAnchor constraintEqualToAnchor:host.centerYAnchor]];
    [NSLayoutConstraint activateConstraints:constraints];
    [host layoutIfNeeded];

    BOOL reduce = RHGKReduceMotion();
    self.overlay.dimView.alpha = 0;
    self.panel.alpha = 0;
    if (!reduce) {
        if (confirm) self.panel.transform = CGAffineTransformMakeTranslation(0, 420);
        else self.panel.transform = CGAffineTransformMakeScale(1.12, 1.12);
    }
    [UIView animateWithDuration:0.2 animations:^{ self.overlay.dimView.alpha = 1; }];
    void (^finish)(BOOL) = ^(BOOL done) {
        self.presented = YES;
        if (self.pendingDismiss) {
            void (^pending)(void) = self.pendingDismiss;
            self.pendingDismiss = nil;
            pending();
        }
    };
    if (reduce) {
        [UIView animateWithDuration:0.15 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{ self.panel.alpha = 1; } completion:finish];
    } else {
        [UIView animateWithDuration:confirm ? 0.5 : 0.42 delay:0 usingSpringWithDamping:confirm ? 0.86 : 0.8 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
            self.panel.alpha = 1;
            self.panel.transform = CGAffineTransformIdentity;
        } completion:finish];
    }
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.panel);
}

- (void)setTitle:(NSString *)title {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ self.title = title; });
        return;
    }
    _title = [title copy];
    self.titleLabel.text = title ?: @"";
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, title);
}

- (void)buttonTapped:(RHGlassCapsuleButton *)button {
    if (self.closing) return;
    void (^handler)(void) = button.action.handler;
    [self dismissWithCompletion:handler];
}

- (void)dismissRunningCancel {
    for (RHGlassAction *action in self.actions) {
        if (action.style == RHGlassActionStyleCancel) { [self dismissWithCompletion:action.handler]; return; }
    }
    [self dismissWithCompletion:nil];
}

- (void)dismissWithCompletion:(void (^)(void))completion {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self dismissWithCompletion:completion]; });
        return;
    }
    if (self.closing) return;
    if (!self.overlay.superview) {
        self.closing = YES;
        [RHGKLiveDialogs() removeObject:self];
        if (completion) completion();
        return;
    }
    if (!self.presented) {
        __weak typeof(self) weakSelf = self;
        void (^previous)(void) = self.pendingDismiss;
        self.pendingDismiss = ^{
            if (previous) previous();
            [weakSelf dismissWithCompletion:completion];
        };
        return;
    }
    self.closing = YES;
    self.overlay.userInteractionEnabled = NO;
    BOOL confirm = self.kind == RHGlassDialogKindConfirm;
    BOOL reduce = RHGKReduceMotion();
    [UIView animateWithDuration:reduce ? 0.15 : (confirm ? 0.24 : 0.18) delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.overlay.dimView.alpha = 0;
        self.panel.alpha = 0;
        if (confirm && !reduce) self.panel.transform = CGAffineTransformMakeTranslation(0, 120);
    } completion:^(BOOL finished) {
        [self.overlay removeFromSuperview];
        [RHGKLiveDialogs() removeObject:self];
        if (completion) completion();
    }];
}

@end

#pragma mark - RHGlassToast

@implementation RHGlassToast

+ (void)show:(NSString *)text {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self show:text]; });
        return;
    }
    static __weak RHGlassView *current;
    [current removeFromSuperview];
    UIWindow *window = RHGKKeyWindow();
    if (!window || text.length == 0) return;

    RHGlassView *toast = [[RHGlassView alloc] initWithLevel:RHGlassLevelFloating];
    toast.cornerRadius = -1;
    toast.userInteractionEnabled = NO;
    toast.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *label = RHGKLabel(text, [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody], UIColor.labelColor, NSTextAlignmentCenter);
    label.numberOfLines = 2;
    [toast.contentView addSubview:label];
    [window addSubview:toast];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:toast.contentView.leadingAnchor constant:12],
        [label.trailingAnchor constraintEqualToAnchor:toast.contentView.trailingAnchor constant:-12],
        [label.topAnchor constraintEqualToAnchor:toast.contentView.topAnchor constant:7],
        [label.bottomAnchor constraintEqualToAnchor:toast.contentView.bottomAnchor constant:-7],
        [toast.centerXAnchor constraintEqualToAnchor:window.centerXAnchor],
        [toast.widthAnchor constraintLessThanOrEqualToAnchor:window.widthAnchor constant:-48],
        [toast.centerYAnchor constraintEqualToAnchor:window.topAnchor constant:CGRectGetHeight(window.bounds) * 0.32]
    ]];
    [window layoutIfNeeded];
    current = toast;
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, text);

    BOOL reduce = RHGKReduceMotion();
    toast.alpha = 0;
    if (!reduce) toast.transform = CGAffineTransformMakeScale(0.92, 0.92);
    [UIView animateWithDuration:reduce ? 0.15 : 0.18 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        toast.alpha = 1;
        toast.transform = CGAffineTransformIdentity;
    } completion:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!toast.superview) return;
        [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
            toast.alpha = 0;
        } completion:^(BOOL finished) {
            [toast removeFromSuperview];
        }];
    });
}

@end
