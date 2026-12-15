// ref https://github.com/XsF1re/FlyJB-App

#import "BlacklistViewController.h"
#include "AppDelegate.h"
#import "AppInfo.h"
#import "UIComponent/RHTheme.h"

#include <math.h>
#include <sys/sysctl.h>

bool hasTrollstoreMarker(const char* path);
bool isRemovableBundlePath(const char* path);

@interface LSApplicationWorkspace : NSObject
+ (id)defaultWorkspace;
- (NSArray*)allApplications;
- (NSArray*)allInstalledApplications;
@end

@interface RHBlacklistCell : RHGroupedCell
@property (nonatomic, strong) UISwitch *appSwitch;
@property (nonatomic, strong) UILongPressGestureRecognizer *longPressRecognizer;
@property (nonatomic) BOOL actionsConfigured;
@property (nonatomic, copy) NSString *representedBundleIdentifier;
@end

@implementation RHBlacklistCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier])) {
        self.imageView.layer.cornerRadius = 9;
        self.imageView.layer.cornerCurve = kCACornerCurveContinuous;
        self.imageView.clipsToBounds = YES;
        self.textLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
        self.textLabel.textColor = RHTheme.textColor;
        self.textLabel.adjustsFontForContentSizeCategory = YES;
        self.detailTextLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
        self.detailTextLabel.textColor = RHTheme.secondaryTextColor;
        self.detailTextLabel.adjustsFontForContentSizeCategory = YES;
        _appSwitch = [UISwitch new];
        _appSwitch.onTintColor = RHTheme.accentFillColor;
        self.accessoryView = _appSwitch;
        _longPressRecognizer = [UILongPressGestureRecognizer new];
        _longPressRecognizer.minimumPressDuration = 1;
        [self.contentView addGestureRecognizer:_longPressRecognizer];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.representedBundleIdentifier = nil;
    self.imageView.image = nil;
    self.textLabel.text = nil;
    self.detailTextLabel.text = nil;
}

@end

@interface BlacklistViewController () <UIGestureRecognizerDelegate> {
    UISearchBar *floatingSearchBar;
    UIView *floatingSearchCapsule;
    NSArray *applications;
    NSArray *appsArray;
    
    NSMutableArray* filteredApps;
    BOOL isFiltered;
    
    BOOL blacklistDisabled;
    BOOL detectionExpanded;
    BOOL refreshingApplications;
    CGFloat lastLayoutWidth;
}
@property (nonatomic, copy) NSDictionary<NSString *, NSNumber *> *appConfiguration;
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *appIconCache;
@property (nonatomic, strong) NSOperationQueue *iconLoadQueue;
@property (nonatomic, strong) NSMutableSet<NSString *> *pendingIconLoads;
@property (nonatomic) NSUInteger iconCacheGeneration;
@end

@implementation BlacklistViewController

- (BOOL)isIOS15Arm64e {
    static BOOL result = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion == 15) {
            cpu_subtype_t cpusubtype = 0;
            size_t len = sizeof(cpusubtype);
            sysctlbyname("hw.cpusubtype", &cpusubtype, &len, NULL, 0);
            result = (cpusubtype & ~CPU_SUBTYPE_MASK) == CPU_SUBTYPE_ARM64E;
        }
    });
    return result;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    for (UIView *view = touch.view; view && view != gestureRecognizer.view; view = view.superview) {
        if ([view isKindOfClass:UIControl.class]) return NO;
    }
    return YES;
}

- (void)detectionDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{ [self refreshDetectionHeader]; });
}

- (void)toggleDetectionCard {
    detectionExpanded = !detectionExpanded;
    [self refreshDetectionHeader];
}

- (void)dismissDetectionCard {
    RHDetectionCenter.shared.dismissedThisLaunch = YES;
    [self refreshDetectionHeader];
}

- (void)refreshDetectionHeader {
    RHDetectionCenter *center = RHDetectionCenter.shared;
    NSArray<NSDictionary<NSString *, NSString *> *> *items = center.items;
    if (![RHDetectionCenter cardEnabled] || center.dismissedThisLaunch || items.count == 0) {
        self.tableView.tableHeaderView = nil;
        return;
    }

    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 1)];
    RHCardView *card = [[RHCardView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.washColor = RHTheme.warningWashColor;
    [container addSubview:card];
    [NSLayoutConstraint activateConstraints:@[
        [card.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:RHTheme.insetGroupedHorizontalInset],
        [card.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-RHTheme.insetGroupedHorizontalInset],
        [card.topAnchor constraintEqualToAnchor:container.topAnchor constant:16],
        [card.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-16]
    ]];

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 12;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:content];
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [content.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [content.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [content.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16]
    ]];

    UIStackView *summary = [[UIStackView alloc] init];
    summary.axis = UILayoutConstraintAxisHorizontal;
    summary.alignment = UIStackViewAlignmentCenter;
    summary.spacing = 12;
    UIImageView *tile = [[UIImageView alloc] initWithImage:[RHTheme tileImageWithSymbol:@"exclamationmark" color:RHTheme.warningColor size:30]];
    [tile.widthAnchor constraintEqualToConstant:30].active = YES;
    [tile.heightAnchor constraintEqualToConstant:30].active = YES;
    [summary addArrangedSubview:tile];

    UIStackView *labels = [[UIStackView alloc] init];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 3;
    UILabel *title = [[UILabel alloc] init];
    title.text = [NSString stringWithFormat:Localized(@"%lu jailbreak traces detected"), (unsigned long)items.count];
    title.font = [RHTheme fontOfSize:17 weight:UIFontWeightSemibold textStyle:UIFontTextStyleHeadline];
    title.textColor = RHTheme.textColor;
    title.numberOfLines = 0;
    title.adjustsFontForContentSizeCategory = YES;
    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = detectionExpanded ? Localized(@"Some apps may detect the jailbreak") : Localized(@"Some apps may detect the jailbreak · Tap to view");
    subtitle.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    subtitle.textColor = RHTheme.secondaryTextColor;
    subtitle.numberOfLines = 0;
    subtitle.adjustsFontForContentSizeCategory = YES;
    [labels addArrangedSubview:title];
    [labels addArrangedSubview:subtitle];
    [summary addArrangedSubview:labels];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close.widthAnchor constraintEqualToConstant:44].active = YES;
    [close.heightAnchor constraintEqualToConstant:44].active = YES;
    [close setImage:[UIImage systemImageNamed:(detectionExpanded ? @"chevron.up" : @"xmark")] forState:UIControlStateNormal];
    close.tintColor = RHTheme.secondaryTextColor;
    if (!detectionExpanded) close.accessibilityLabel = Localized(@"Don't show again this launch");
    [close addTarget:self action:(detectionExpanded ? @selector(toggleDetectionCard) : @selector(dismissDetectionCard)) forControlEvents:UIControlEventTouchUpInside];
    [summary addArrangedSubview:close];
    [content addArrangedSubview:summary];

    if (detectionExpanded) {
        for (NSUInteger idx = 0; idx < items.count; idx++) {
            NSDictionary *item = items[idx];
            UIStackView *row = [[UIStackView alloc] init];
            row.axis = UILayoutConstraintAxisHorizontal;
            row.alignment = UIStackViewAlignmentTop;
            row.spacing = 10;
            UIView *dot = [[UIView alloc] init];
            dot.backgroundColor = RHTheme.warningColor;
            dot.layer.cornerRadius = 3.5;
            [dot.widthAnchor constraintEqualToConstant:7].active = YES;
            [dot.heightAnchor constraintEqualToConstant:7].active = YES;
            [row addArrangedSubview:dot];

            UIStackView *textStack = [[UIStackView alloc] init];
            textStack.axis = UILayoutConstraintAxisVertical;
            textStack.spacing = 3;
            UILabel *itemTitle = [[UILabel alloc] init];
            itemTitle.text = item[@"title"] ?: @"";
            itemTitle.font = [RHTheme fontOfSize:15 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
            itemTitle.textColor = RHTheme.textColor;
            itemTitle.numberOfLines = 0;
            itemTitle.adjustsFontForContentSizeCategory = YES;
            [textStack addArrangedSubview:itemTitle];
            NSString *detail = item[@"detail"] ?: @"";
            if (detail.length) {
                UILabel *itemDetail = [[UILabel alloc] init];
                itemDetail.text = detail;
                itemDetail.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
                itemDetail.textColor = RHTheme.secondaryTextColor;
                itemDetail.numberOfLines = 0;
                itemDetail.adjustsFontForContentSizeCategory = YES;
                [textStack addArrangedSubview:itemDetail];
            }
            [row addArrangedSubview:textStack];
            [content addArrangedSubview:row];
            if (idx + 1 < items.count) {
                UIView *separator = [[UIView alloc] init];
                separator.backgroundColor = RHTheme.separatorColor;
                [separator.heightAnchor constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale].active = YES;
                [content addArrangedSubview:separator];
            }
        }
        UIButton *dismiss = [UIButton buttonWithType:UIButtonTypeSystem];
        [dismiss setTitle:Localized(@"Don't show again this launch") forState:UIControlStateNormal];
        dismiss.titleLabel.font = [RHTheme fontOfSize:15 weight:UIFontWeightSemibold textStyle:UIFontTextStyleSubheadline];
        dismiss.titleLabel.adjustsFontForContentSizeCategory = YES;
        [dismiss setTitleColor:RHTheme.accentColor forState:UIControlStateNormal];
        [dismiss.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        dismiss.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [dismiss addTarget:self action:@selector(dismissDetectionCard) forControlEvents:UIControlEventTouchUpInside];
        [content addArrangedSubview:dismiss];
    }
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleDetectionCard)];
    tap.delegate = self;
    [card addGestureRecognizer:tap];
    CGFloat height = [container systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                           withHorizontalFittingPriority:UILayoutPriorityRequired
                                 verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
    container.frame = CGRectMake(0, 0, width, ceil(height));
    self.tableView.tableHeaderView = container;
}

- (void)refreshSpinlockFooter {
    // Same condition as the old pop-up: iOS 15 arm64e with the spinlock fix applied.
    if (![self isIOS15Arm64e] || ![[AppDelegate getDefaultsForKey:@"spinlockFixApplied"] boolValue]) {
        self.tableView.tableFooterView = nil;
        return;
    }
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) return;
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 1)];
    UIStackView *row = [[UIStackView alloc] init];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentTop;
    row.spacing = 8;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [footer addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.leadingAnchor constraintEqualToAnchor:footer.leadingAnchor constant:20],
        [row.trailingAnchor constraintEqualToAnchor:footer.trailingAnchor constant:-20],
        [row.topAnchor constraintEqualToAnchor:footer.topAnchor constant:14],
        [row.bottomAnchor constraintEqualToAnchor:footer.bottomAnchor constant:-14]
    ]];
    UILabel *mark = [[UILabel alloc] init];
    mark.text = @"!";
    mark.textColor = RHTheme.warningColor;
    mark.font = [RHTheme fontOfSize:13 weight:UIFontWeightSemibold textStyle:UIFontTextStyleFootnote];
    mark.adjustsFontForContentSizeCategory = YES;
    [mark setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [mark setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [row addArrangedSubview:mark];
    UILabel *message = [[UILabel alloc] init];
    NSString *warning = Localized(@"\nFor iOS15 A12+ devices:\n\nthe blacklisted app will have its app extension disabled, and may cause a spinlock panic when the app is running in the foreground/background.\n\nYou can first try disabling tweak injection for this app in Choicy, and only blacklist the app if it doesn't work.");
    message.text = [warning stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    message.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleFootnote];
    message.textColor = RHTheme.secondaryTextColor;
    message.numberOfLines = 0;
    message.adjustsFontForContentSizeCategory = YES;
    [row addArrangedSubview:message];
    CGFloat height = [footer systemLayoutSizeFittingSize:CGSizeMake(width, UIViewNoIntrinsicMetric)
                        withHorizontalFittingPriority:UILayoutPriorityRequired
                              verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
    footer.frame = CGRectMake(0, 0, width, ceil(height));
    self.tableView.tableFooterView = footer;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (fabs(width - lastLayoutWidth) > 0.5) {
        lastLayoutWidth = width;
        [self refreshDetectionHeader];
        [self refreshSpinlockFooter];
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (self.isViewLoaded && ![self.traitCollection.preferredContentSizeCategory isEqualToString:previousTraitCollection.preferredContentSizeCategory]) {
        [self refreshDetectionHeader];
        [self refreshSpinlockFooter];
    }
}

+ (instancetype)sharedInstance {
    static BlacklistViewController* sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

-(void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    if(isFiltered) {
        self->appsArray = [self sortAppList:YES];
    }
    isFiltered = false;
    [self.tableView reloadData];
}

-(void)reloadSearch {
    NSString* searchText = floatingSearchBar.text;
    if(searchText.length == 0) {
        isFiltered = false;
    } else {
        isFiltered = true;
        filteredApps = [[NSMutableArray alloc] init];
        searchText = searchText.lowercaseString;
        for (RHMInstalledAppInfo* app in appsArray) {
            NSRange nameRange = [app.name.lowercaseString rangeOfString:searchText options:NSCaseInsensitiveSearch];
            NSRange bundleIdRange = [app.bundleIdentifier.lowercaseString rangeOfString:searchText options:NSCaseInsensitiveSearch];
            if(nameRange.location != NSNotFound || bundleIdRange.location != NSNotFound) {
                [filteredApps addObject:app];
            }
        }
    }
}

-(void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self reloadSearch];
    [self.tableView reloadData];
}


- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.hidden = NO;
    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.backgroundView = [[RHBackdropView alloc] initWithFrame:self.tableView.bounds];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.separatorColor = RHTheme.separatorColor;
    self.tableView.sectionHeaderTopPadding = 16;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 64;
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 66, 0, 0);
    [self.tableView registerClass:RHBlacklistCell.class forCellReuseIdentifier:@"Cell"];
    [self setContentScrollView:self.tableView forEdge:NSDirectionalRectEdgeTop];
    self.definesPresentationContext = YES;

    
    [RHTheme applyInlineTitle:Localized(@"Blacklist") toViewController:self];
    
    [self refreshAppConfiguration];
    self.appIconCache = [NSCache new];
    self.appIconCache.countLimit = 512;
    self.appIconCache.totalCostLimit = 24 * 1024 * 1024;
    self.pendingIconLoads = [NSMutableSet new];
    self.iconLoadQueue = [NSOperationQueue new];
    self.iconLoadQueue.name = @"RootHide.BlacklistIcons";
    self.iconLoadQueue.maxConcurrentOperationCount = 2;
    self.iconLoadQueue.qualityOfService = NSQualityOfServiceUserInitiated;
    detectionExpanded = NO;
    
    isFiltered = false;
    
    [self buildFloatingSearch];
    
    UIRefreshControl *refreshControl = [[UIRefreshControl alloc] init];
    refreshControl.tintColor = RHTheme.secondaryTextColor;
    [refreshControl addTarget:self action:@selector(manualRefresh) forControlEvents:UIControlEventValueChanged];
    self.tableView.refreshControl = refreshControl;
    
    self->applications = @[];
    self->appsArray = @[];
    [self startRefresh:YES];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(autoRefresh)
                                          name:UIApplicationWillEnterForegroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(detectionDidChange:)
                                                  name:RHDetectionDidChangeNotification object:nil];
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (void)startRefresh:(BOOL)resort {
    if (refreshingApplications) return;
    refreshingApplications = YES;
    [self.tableView.refreshControl beginRefreshing];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSArray* newData = [self updateData];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshAppConfiguration];
            self.iconCacheGeneration++;
            [self.iconLoadQueue cancelAllOperations];
            [self.pendingIconLoads removeAllObjects];
            [self.appIconCache removeAllObjects];
            self->applications = newData;
            self->appsArray = [self sortAppList:resort];
            [self reloadSearch];
            [self.tableView reloadData];
            [self.tableView.refreshControl endRefreshing];
            self->refreshingApplications = NO;
        });
    });
}

- (void)manualRefresh {
    [self startRefresh:YES];
}

- (void)autoRefresh {
    [self startRefresh:NO];
}

// TrollFools/CocoaTop-style floating capsule search: 48pt, thick blur, hairline, soft shadow,
// sits above the dock and rises with the keyboard.
- (void)buildFloatingSearch {
    const CGFloat height = 48;
    UIView *host = self.navigationController ? self.navigationController.view : self.view;

    UIView *capsule = [UIView new];
    capsule.translatesAutoresizingMaskIntoConstraints = NO;
    capsule.layer.shadowColor = UIColor.blackColor.CGColor;
    capsule.layer.shadowOpacity = 0.12;
    capsule.layer.shadowRadius = 14;
    capsule.layer.shadowOffset = CGSizeMake(0, 4);

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThickMaterial]];
    blur.translatesAutoresizingMaskIntoConstraints = NO;
    blur.layer.cornerRadius = height / 2;
    blur.layer.cornerCurve = kCACornerCurveContinuous;
    blur.layer.masksToBounds = YES;
    blur.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
    blur.layer.borderColor = [UIColor.separatorColor colorWithAlphaComponent:0.25].CGColor;
    [capsule addSubview:blur];

    UISearchBar *bar = [UISearchBar new];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    bar.searchBarStyle = UISearchBarStyleMinimal;
    bar.backgroundImage = [UIImage new];
    bar.delegate = self;
    bar.placeholder = Localized(@"name or identifier");
    bar.tintColor = RHTheme.accentColor;
    bar.autocapitalizationType = UITextAutocapitalizationTypeNone;
    bar.autocorrectionType = UITextAutocorrectionTypeNo;
    bar.searchTextField.backgroundColor = UIColor.clearColor;
    bar.searchTextField.borderStyle = UITextBorderStyleNone;
    bar.searchTextField.font = [RHTheme fontOfSize:16 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
    bar.searchTextField.clearButtonMode = UITextFieldViewModeWhileEditing;
    [blur.contentView addSubview:bar];

    [host addSubview:capsule];
    UILayoutGuide *safe = host.safeAreaLayoutGuide;
    NSLayoutConstraint *rest = [capsule.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8];
    rest.priority = UILayoutPriorityDefaultLow;
    [NSLayoutConstraint activateConstraints:@[
        [capsule.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [capsule.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],
        [capsule.heightAnchor constraintEqualToConstant:height],
        [capsule.bottomAnchor constraintLessThanOrEqualToAnchor:safe.bottomAnchor constant:-8],
        [capsule.bottomAnchor constraintLessThanOrEqualToAnchor:host.keyboardLayoutGuide.topAnchor constant:-8],
        rest,
        [blur.leadingAnchor constraintEqualToAnchor:capsule.leadingAnchor],
        [blur.trailingAnchor constraintEqualToAnchor:capsule.trailingAnchor],
        [blur.topAnchor constraintEqualToAnchor:capsule.topAnchor],
        [blur.bottomAnchor constraintEqualToAnchor:capsule.bottomAnchor],
        [bar.leadingAnchor constraintEqualToAnchor:blur.contentView.leadingAnchor constant:6],
        [bar.trailingAnchor constraintEqualToAnchor:blur.contentView.trailingAnchor constant:-6],
        [bar.centerYAnchor constraintEqualToAnchor:blur.contentView.centerYAnchor],
    ]];
    floatingSearchCapsule = capsule;
    floatingSearchBar = bar;

    UIEdgeInsets inset = self.tableView.contentInset;
    inset.bottom += height + 16;
    self.tableView.contentInset = inset;
    UIEdgeInsets indicator = self.tableView.verticalScrollIndicatorInsets;
    indicator.bottom += height + 16;
    self.tableView.verticalScrollIndicatorInsets = indicator;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [floatingSearchBar resignFirstResponder];
    floatingSearchCapsule.hidden = YES;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    floatingSearchCapsule.hidden = NO;
    if (floatingSearchCapsule.superview) [floatingSearchCapsule.superview bringSubviewToFront:floatingSearchCapsule];
    if ([self refreshAppConfiguration]) {
        self->appsArray = [self sortAppList:YES];
        [self reloadSearch];
        [self.tableView reloadData];
    }
    if (!refreshingApplications) {
        [self.tableView.refreshControl beginRefreshing];
        [self.tableView.refreshControl endRefreshing];
    }
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (BOOL)refreshAppConfiguration {
    NSDictionary *configuration = [AppDelegate getDefaultsForKey:@"appconfig"] ?: @{};
    BOOL disabled = [[AppDelegate getDefaultsForKey:@"blacklistDisabled"] boolValue];
    BOOL changed = ![self.appConfiguration isEqualToDictionary:configuration] || blacklistDisabled != disabled;
    self.appConfiguration = configuration;
    blacklistDisabled = disabled;
    return changed;
}

- (NSArray*)sortAppList:(BOOL)sortWithStatus {
    NSArray *result = nil;
    
    if(sortWithStatus)
    {
        NSDictionary *appconfig = self.appConfiguration;
        
        result = [applications sortedArrayUsingComparator:^NSComparisonResult(RHMInstalledAppInfo*app1, RHMInstalledAppInfo*app2) {

            BOOL enabled1 = [[appconfig objectForKey:app1.bundleIdentifier] boolValue];
            BOOL enabled2 = [[appconfig objectForKey:app2.bundleIdentifier] boolValue];
            
            if((enabled1&&!enabled2) || (!enabled1&&enabled2)) {
                return [@(enabled2) compare:@(enabled1)];
            }
            
            if(app1.isHiddenApp || app2.isHiddenApp) {
                return (enabled1&&enabled2) ? [@(app2.isHiddenApp) compare:@(app1.isHiddenApp)] : [@(app1.isHiddenApp) compare:@(app2.isHiddenApp)];
            }
            
            return [app1.name localizedStandardCompare:app2.name];
        }];
    }
    else
    {
        NSMutableArray *newapps = [NSMutableArray array];
        [applications enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*newobj, NSUInteger idx, BOOL * _Nonnull stop) {
            __block BOOL hasBeenContained = NO;
            [self->appsArray enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*obj, NSUInteger idx, BOOL * _Nonnull stop) {
                if ([obj.bundleIdentifier isEqualToString:newobj.bundleIdentifier]) {
                    hasBeenContained = YES;
                    *stop = YES;
                }
            }];
            if (!hasBeenContained) {
                [newapps addObject:newobj];
            }
        }];
        
        NSMutableArray *tmpArray = [NSMutableArray array];
        [self->appsArray enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*obj, NSUInteger idx, BOOL * _Nonnull stop) {
            [applications enumerateObjectsUsingBlock:^(RHMInstalledAppInfo*newobj, NSUInteger idx, BOOL * _Nonnull stop) {
                if ([obj.bundleIdentifier isEqualToString:newobj.bundleIdentifier]) {
                    [tmpArray addObject:newobj];
                    *stop = YES;
                }
            }];
        }];

        [tmpArray addObjectsFromArray:newapps];
        result = tmpArray.copy;
    }
    
    return result;
}

- (NSArray*)updateData {
    NSMutableArray* applications = [NSMutableArray new];
    NSArray* allInstalledApplications = [LSApplicationWorkspace.defaultWorkspace allInstalledApplications];
    for(id proxy in allInstalledApplications)
    {
        RHMInstalledAppInfo* app = [RHMInstalledAppInfo appWithPrivateProxy:proxy];
        //if(!app.isHiddenApp && ([app.applicationType containsString:@"User"]))
        //some apps can be installed in trollstore but detect jailbreak
        if(!app.isHiddenApp
           && ![app.bundleIdentifier hasPrefix:@"com.apple."]
           && isRemovableBundlePath(app.bundleURL.path.fileSystemRepresentation))
        {
            [applications addObject:app];
        }
    }
    
    return applications;
}

#pragma mark - Table view data source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return isFiltered? filteredApps.count : appsArray.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"Applist";
}

- (nullable UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    return [[UIView alloc] init];
}
- (nullable UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    return [[UIView alloc] init];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];//
}

- (void)loadIconForApp:(RHMInstalledAppInfo *)app {
    NSString *identifier = app.bundleIdentifier;
    if (!identifier.length || [self.pendingIconLoads containsObject:identifier]) return;
    [self.pendingIconLoads addObject:identifier];
    NSUInteger generation = self.iconCacheGeneration;
    CGFloat scale = self.tableView.traitCollection.displayScale ?: UIScreen.mainScreen.scale;
    [self.iconLoadQueue addOperationWithBlock:^{
        @autoreleasepool {
            UIImage *image = app.icon;
            UIImage *icon = nil;
            if (image) {
                UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
                format.scale = scale;
                format.opaque = NO;
                UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(38, 38) format:format];
                icon = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
                    [image drawInRect:CGRectMake(0, 0, 38, 38)];
                }];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                // Discard work belonging to a previous app-list refresh.
                if (generation != self.iconCacheGeneration) return;
                [self.pendingIconLoads removeObject:identifier];
                if (!icon) return;
                CGImageRef cgImage = icon.CGImage;
                NSUInteger cost = cgImage ? CGImageGetBytesPerRow(cgImage) * CGImageGetHeight(cgImage) : 38 * 38 * 4;
                [self.appIconCache setObject:icon forKey:identifier cost:cost];
                for (RHBlacklistCell *cell in self.tableView.visibleCells) {
                    if ([cell.representedBundleIdentifier isEqualToString:identifier]) {
                        cell.imageView.image = icon;
                        [cell setNeedsLayout];
                    }
                }
            });
        }
    }];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RHBlacklistCell *cell = (RHBlacklistCell *)[tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    
    RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
    
    cell.representedBundleIdentifier = app.bundleIdentifier;
    UIImage *icon = [self.appIconCache objectForKey:app.bundleIdentifier];
    cell.imageView.image = icon ?: [RHTheme tileImageWithSymbol:@"square.grid.2x2.fill" color:RHTheme.secondaryTextColor size:38];
    if (!icon) [self loadIconForApp:app];
    
    cell.textLabel.text = app.name;
    cell.detailTextLabel.text = app.bundleIdentifier;
    [cell.appSwitch setOn:!blacklistDisabled && [self.appConfiguration[app.bundleIdentifier] boolValue] animated:NO];
    if (!cell.actionsConfigured) {
        [cell.appSwitch addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.longPressRecognizer.delegate = self;
        [cell.longPressRecognizer addTarget:self action:@selector(cellLongPress:)];
        cell.actionsConfigured = YES;
    }
    
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([cell isKindOfClass:RHGroupedCell.class]) [(RHGroupedCell *)cell rh_applyPositionInTableView:tableView indexPath:indexPath];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 64; }

- (NSIndexPath *)indexPathForView:(UIView *)view {
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    return view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
}

- (void)cellLongPress:(UIGestureRecognizer *)recognizer
{
    if (recognizer.state == UIGestureRecognizerStateBegan)
    {
        NSIndexPath *indexPath = [self indexPathForView:recognizer.view];
        if (!indexPath) return;
        
        RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
        
        if(hasTrollstoreMarker(app.bundleURL.path.fileSystemRepresentation)) return;
        
        UIAlertController* appMenuAlert = [UIAlertController alertControllerWithTitle:app.name?:@"" message:app.bundleIdentifier?:@"" preferredStyle:UIAlertControllerStyleActionSheet];
        
        UIAlertAction* cleanAction = [UIAlertAction actionWithTitle:Localized(@"Clear App Data") style:UIAlertActionStyleDefault handler:^(UIAlertAction* action)
        {
            void killAllForBundle(const char* bundlePath);
            killAllForBundle(app.bundleURL.path.UTF8String);
            
            NSString* error = nil;
            if(geteuid()==0 && getegid()==0) {
                NSString* clearAppData(RHMInstalledAppInfo* app);
                error = clearAppData(app);
            } else {
                NSString* RootUserClearAppData(RHMInstalledAppInfo* app);
                error = RootUserClearAppData(app);
            }
            if(error) {
                [AppDelegate showMessage:error title:Localized(@"Error")];
            } else {
                [AppDelegate showMessage:@"" title:Localized(@"Cleaned up")];
            }
        }];
        [appMenuAlert addAction:cleanAction];
        
        UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:Localized(@"Cancel") style:UIAlertActionStyleCancel handler:^(UIAlertAction* action)
        {
        }];
        [appMenuAlert addAction:cancelAction];
        
        //fix crashing on ipad
        appMenuAlert.popoverPresentationController.sourceView = recognizer.view;
        appMenuAlert.popoverPresentationController.sourceRect = recognizer.view.bounds;
        
        [AppDelegate showAlert:appMenuAlert];
    }
}

- (void)switchChanged:(id)sender {
    UISwitch *switchInCell = (UISwitch *)sender;
    NSIndexPath *indexPath = [self indexPathForView:switchInCell];
    if (!indexPath) return;
    
    RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
    
    if(blacklistDisabled)
    {
        [switchInCell setOn:NO];
        
        NSString* msg = Localized(@"Blacklist is not supported in current environment.");
        if([NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.bootstrapped")]
           || [NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.thebootstrapped")])
        {
            msg = Localized(@"Apps are blacklisted by default in current environment, just disable tweaks for this app in the AppList of Bootstrap.");
        }
        
        [AppDelegate showMessage:msg title:@""];
        
        return;
    }
    
    
    if([NSFileManager.defaultManager fileExistsAtPath:jbroot(@"/.thebootstrapped")])
    {
        if([NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingString:@"/../.appbackup"]]
           || [NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingPathExtension:@"appbackup"]]
           || [NSFileManager.defaultManager fileExistsAtPath:[app.bundleURL.path stringByAppendingPathComponent:@".jbroot"]])
        {
            [AppDelegate showMessage:Localized(@"This app is tweaked by Bootstrap, please disable tweak for it in the AppList of Bootstrap first.") title:@""];
            [switchInCell setOn:NO];
            return;
        }
    }
    
    // The iOS 15 A12+ spinlock warning is no longer a pop-up: it is the list footer (refreshSpinlockFooter).
    
    NSMutableDictionary* appconfig = [[AppDelegate getDefaultsForKey:@"appconfig"] mutableCopy];
    if(!appconfig) appconfig = [[NSMutableDictionary alloc] init];
    [appconfig setObject:@(switchInCell.on) forKey:app.bundleIdentifier];
    [AppDelegate setDefaults:appconfig forKey:@"appconfig"];
    self.appConfiguration = appconfig;
    
    void killAllForBundle(const char* bundlePath);
    killAllForBundle(app.bundleURL.path.UTF8String);
    
}
@end
