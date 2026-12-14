#import "SettingViewController.h"
#include "AppDelegate.h"
#import "UIComponent/RHTheme.h"
#include <math.h>
#include <sys/mount.h>
#include <spawn.h>

@interface SettingViewController ()

@property (nonatomic, retain) NSMutableArray *menuData;
@property (nonatomic, strong) UIView *heroHeaderView;
@property (nonatomic, strong) RHCardView *heroCard;
@property (nonatomic, strong) UIImageView *heroIconView;
@property (nonatomic, strong) UIView *heroRainbowView;
@property (nonatomic, strong) CAGradientLayer *heroRainbowLayer;
@property (nonatomic) CGFloat heroHeaderWidth;

@end

@implementation SettingViewController

+ (instancetype)sharedInstance {
    static SettingViewController* sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (void)reloadMenu {
    NSString *rulesFilePath = jbroot(@"/var/mobile/Library/RootHide/varCleanRules-custom.plist");
    NSCharacterSet *CharacterSet = [NSCharacterSet URLQueryAllowedCharacterSet];
    NSString *encodedURLString = [rulesFilePath stringByAddingPercentEncodingWithAllowedCharacters:CharacterSet];
    NSURL *filzaURL = [NSURL URLWithString:[@"filza://view" stringByAppendingString:encodedURLString]];
    
    self.menuData = @[
        @{
            @"groupTitle": Localized(@"General"),
            @"items": @[
                @{
                    @"textLabel": Localized(@"Whitelist Mode"),
                    @"detailTextLabel": Localized(@"auto blacklist newly installed apps"),
                    @"type": @"switch",
                    @"switchKey": @"whitelistMode",
                    @"disabled": @YES,
                    @"symbol": @"circle.lefthalf.filled",
                    @"color": RHTheme.accentColor
                },
                @{
                    @"textLabel": Localized(@"Jailbreak Trace Detection"),
                    @"detailTextLabel": Localized(@"Results show at the top of the Blacklist page"),
                    @"type": @"switch",
                    @"status": @([RHDetectionCenter cardEnabled]),
                    @"action": ^(BOOL on) {
                        [AppDelegate setDefaults:@(on) forKey:@"detectionCardEnabled"];
                        [[NSNotificationCenter defaultCenter] postNotificationName:RHDetectionDidChangeNotification object:nil];
                    },
                    @"symbol": @"exclamationmark.triangle",
                    @"color": RHTheme.warningColor
                },
            ]
        },
        @{
            @"groupTitle": Localized(@"Advanced"),
            @"items": @[
                @{
                    @"textLabel": Localized(@"Edit varClean Rules"),
                    @"detailTextLabel": Localized(@"view the rules file in Filza"),
                    @"type": @"url",
                    @"url": filzaURL.absoluteString,
                    @"symbol": @"pencil",
                    @"color": RHTheme.okColor
                },
            ]
        },
    ].mutableCopy;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.hidden = NO;
    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.tableFooterView = [[UIView alloc] init];
    self.tableView.backgroundView = [[RHBackdropView alloc] initWithFrame:self.tableView.bounds];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.separatorColor = RHTheme.separatorColor;
    self.tableView.sectionHeaderTopPadding = 16;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 64;
    [self.tableView registerClass:RHListCell.class forCellReuseIdentifier:@"Cell"];
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 62, 0, 16);
    self.tableView.cellLayoutMarginsFollowReadableWidth = NO;
    
    [self setTitle:Localized(@"Settings")];
    
    [self reloadMenu];
    [self buildHeroHeader];
}

- (UIImage *)applicationIcon {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    NSDictionary *icons = info[@"CFBundleIcons"];
    NSDictionary *primary = icons[@"CFBundlePrimaryIcon"];
    NSArray *iconFiles = primary[@"CFBundleIconFiles"];
    NSString *iconName = iconFiles.lastObject;
    UIImage *icon = iconName.length ? [UIImage imageNamed:iconName] : nil;
    if (!icon) icon = [UIImage imageNamed:@"AppIcon"];
    return icon;
}

- (void)buildHeroHeader {
    CGFloat contentInset = RHTheme.cardContentInset;
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    self.heroHeaderView = container;
    self.heroCard = [[RHCardView alloc] initWithFrame:CGRectZero];
    self.heroCard.cornerRadius = RHTheme.cardCornerRadius;
    self.heroCard.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:self.heroCard];

    UIImage *icon = [self applicationIcon] ?: [RHTheme tileImageWithSymbol:@"app.fill" color:RHTheme.accentColor size:64];
    self.heroIconView = [[UIImageView alloc] initWithImage:icon];
    self.heroIconView.translatesAutoresizingMaskIntoConstraints = NO;
    self.heroIconView.contentMode = UIViewContentModeScaleAspectFill;
    self.heroIconView.clipsToBounds = YES;
    self.heroIconView.layer.cornerRadius = 15;
    self.heroIconView.layer.cornerCurve = kCACornerCurveContinuous;
    [self.heroCard addSubview:self.heroIconView];

    UILabel *title = [UILabel new];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"RootHide Manager";
    title.font = [RHTheme fontOfSize:22 weight:UIFontWeightBold textStyle:UIFontTextStyleTitle2];
    title.textColor = RHTheme.textColor;
    title.numberOfLines = 0;
    title.adjustsFontForContentSizeCategory = YES;
    UILabel *subtitle = [UILabel new];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    NSString *version = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"";
    subtitle.text = [NSString stringWithFormat:Localized(@"Version %@"), version];
    subtitle.font = [RHTheme fontOfSize:15 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    subtitle.textColor = RHTheme.secondaryTextColor;
    subtitle.numberOfLines = 0;
    subtitle.adjustsFontForContentSizeCategory = YES;
    UIStackView *heroTextStack = [[UIStackView alloc] initWithArrangedSubviews:@[title, subtitle]];
    heroTextStack.translatesAutoresizingMaskIntoConstraints = NO;
    heroTextStack.axis = UILayoutConstraintAxisVertical;
    heroTextStack.alignment = UIStackViewAlignmentFill;
    heroTextStack.spacing = 4;
    [self.heroCard addSubview:heroTextStack];

    self.heroRainbowView = [UIView new];
    self.heroRainbowView.translatesAutoresizingMaskIntoConstraints = NO;
    self.heroRainbowView.clipsToBounds = YES;
    self.heroRainbowView.layer.cornerRadius = 1.5;
    [self.heroCard addSubview:self.heroRainbowView];
    self.heroRainbowLayer = [CAGradientLayer layer];
    self.heroRainbowLayer.startPoint = CGPointMake(0, 0.5);
    self.heroRainbowLayer.endPoint = CGPointMake(1, 0.5);
    self.heroRainbowLayer.opacity = 0.85;
    NSMutableArray *rainbowCGColors = [NSMutableArray array];
    for (UIColor *color in RHTheme.rainbowColors) [rainbowCGColors addObject:(id)color.CGColor];
    self.heroRainbowLayer.colors = rainbowCGColors;
    [self.heroRainbowView.layer addSublayer:self.heroRainbowLayer];

    [NSLayoutConstraint activateConstraints:@[
        [self.heroCard.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
        [self.heroCard.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [self.heroCard.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-8],
        [self.heroIconView.topAnchor constraintEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [self.heroIconView.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:contentInset],
        [self.heroIconView.widthAnchor constraintEqualToConstant:64],
        [self.heroIconView.heightAnchor constraintEqualToConstant:64],
        [heroTextStack.leadingAnchor constraintEqualToAnchor:self.heroIconView.trailingAnchor constant:14],
        [heroTextStack.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-contentInset],
        [heroTextStack.topAnchor constraintGreaterThanOrEqualToAnchor:self.heroCard.topAnchor constant:contentInset],
        [heroTextStack.bottomAnchor constraintLessThanOrEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset],
        [heroTextStack.centerYAnchor constraintEqualToAnchor:self.heroIconView.centerYAnchor],
        [self.heroRainbowView.leadingAnchor constraintEqualToAnchor:self.heroCard.leadingAnchor constant:contentInset],
        [self.heroRainbowView.trailingAnchor constraintEqualToAnchor:self.heroCard.trailingAnchor constant:-contentInset],
        [self.heroRainbowView.topAnchor constraintEqualToAnchor:self.heroIconView.bottomAnchor constant:16],
        [self.heroRainbowView.heightAnchor constraintEqualToConstant:3],
        [self.heroRainbowView.bottomAnchor constraintEqualToAnchor:self.heroCard.bottomAnchor constant:-contentInset]
    ]];
    self.tableView.tableHeaderView = container;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadMenu];
    [self.tableView reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *header = self.heroHeaderView;
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (!header || width <= 0) return;
    header.frame = CGRectMake(0, 0, width, header.frame.size.height);
    CGSize fitting = [header systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                         withHorizontalFittingPriority:UILayoutPriorityRequired
                               verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    if (fabs(header.frame.size.height - fitting.height) > 0.5 || fabs(self.heroHeaderWidth - width) > 0.5) {
        self.heroHeaderWidth = width;
        header.frame = CGRectMake(0, 0, width, fitting.height);
        self.tableView.tableHeaderView = header;
    }
    [header layoutIfNeeded];
    self.heroRainbowLayer.frame = self.heroRainbowView.bounds;
}

#pragma mark - Table view data source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.menuData.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSDictionary *groupData = self.menuData[section];
    NSArray *items = groupData[@"items"];
    return items.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *groupData = self.menuData[section];
    return groupData[@"groupTitle"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RHListCell *cell = (RHListCell *)[tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    NSDictionary *groupData = self.menuData[indexPath.section];
    NSArray *items = groupData[@"items"];
    
    NSDictionary *item = items[indexPath.row];
    cell.primaryLabel.text = item[@"textLabel"];
    cell.secondaryLabel.text = item[@"detailTextLabel"];
    cell.secondaryLabel.hidden = [item[@"detailTextLabel"] length] == 0;
    cell.contentView.backgroundColor = UIColor.clearColor;
    cell.primaryLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
    cell.primaryLabel.textColor = RHTheme.textColor;
    cell.secondaryLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    cell.secondaryLabel.textColor = RHTheme.secondaryTextColor;
    [cell setMinimumContentHeight:cell.secondaryLabel.hidden ? 56 : 64];
    if (item[@"symbol"] && item[@"color"]) {
        cell.leadingIconView.image = [RHTheme tileImageWithSymbol:item[@"symbol"] color:item[@"color"] size:32];
    }
    
    NSDictionary* settings = [AppDelegate getDefaultsForKey:@"settings"];
    if([item[@"type"] isEqualToString:@"switch"]) {
        UISwitch *theSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
        theSwitch.onTintColor = RHTheme.accentFillColor;
        if(item[@"status"])
            [theSwitch setOn:[item[@"status"] boolValue] ];
        else
            [theSwitch setOn:[[settings objectForKey:item[@"switchKey"]] boolValue] ];
        [theSwitch addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        if(item[@"disabled"])[theSwitch setEnabled:![item[@"disabled"] boolValue]];
        [cell setTrailingAccessoryView:theSwitch width:theSwitch.intrinsicContentSize.width];
    }
    
    if([item[@"type"] isEqualToString:@"url"]) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
        UIImageView *chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right" withConfiguration:configuration]];
        chevron.tintColor = RHTheme.tertiaryTextColor;
        chevron.contentMode = UIViewContentModeScaleAspectFit;
        [cell setTrailingAccessoryView:chevron width:chevron.intrinsicContentSize.width];
    }
    
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    UIBackgroundConfiguration *base = [UIBackgroundConfiguration listGroupedCellConfiguration];
    base.backgroundColor = RHTheme.cardColor;
    base.visualEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    base.cornerRadius = RHTheme.cardCornerRadius;
    cell.configurationUpdateHandler = ^(UITableViewCell *updatedCell, UICellConfigurationState *state) {
        UIBackgroundConfiguration *background = [base updatedConfigurationForState:state];
        if (state.isHighlighted || state.isSelected) {
            background.backgroundColor = [RHTheme.accentColor colorWithAlphaComponent:0.12];
            background.visualEffect = nil;
        }
        updatedCell.backgroundConfiguration = background;
    };
    [cell setNeedsUpdateConfiguration];
}

- (void)switchChanged:(id)sender {
    UISwitch *switchInCell = (UISwitch *)sender;
    CGPoint pos = [switchInCell convertPoint:switchInCell.bounds.origin toView:self.tableView];
    NSIndexPath *indexPath = [self.tableView indexPathForRowAtPoint:pos];
    
    NSDictionary *groupData = self.menuData[indexPath.section];
    NSArray *items = groupData[@"items"];
    
    NSDictionary *item = items[indexPath.row];
    
    if(item[@"switchKey"]) {
        NSMutableDictionary* settings = [AppDelegate getDefaultsForKey:@"settings"];
        if(!settings) settings = [[NSMutableDictionary alloc] init];
        [settings setObject:@(switchInCell.on) forKey:item[@"switchKey"]];
        [AppDelegate setDefaults:settings forKey:@"settings"];
    }
    else if(item[@"action"]) {
        ((void(^)(BOOL))item[@"action"])(switchInCell.on);
    }
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *container = [UIView new];
    UILabel *label = [UILabel new];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = self.menuData[section][@"groupTitle"];
    label.font = [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleSubheadline];
    label.textColor = RHTheme.secondaryTextColor;
    [container addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [label.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
        [label.topAnchor constraintEqualToAnchor:container.topAnchor constant:8],
        [label.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-6]
    ]];
    return container;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section { return 32; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];//
    
    NSDictionary *groupData = self.menuData[indexPath.section];
    NSArray *items = groupData[@"items"];
    
    NSDictionary *item = items[indexPath.row];
    
    if([item[@"type"] isEqualToString:@"url"]) {
        NSURL* url = [NSURL URLWithString:item[@"url"]];
        BOOL canOpen = [[UIApplication sharedApplication] canOpenURL:url];
        if(canOpen) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        } else {
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:Localized(@"URL") message:item[@"url"] preferredStyle:UIAlertControllerStyleAlert];
            
            [alert addAction:[UIAlertAction actionWithTitle:Localized(@"Got It") style:UIAlertActionStyleDefault handler:nil]];
            [self.navigationController presentViewController:alert animated:YES completion:nil];
        }
    }
}
@end
