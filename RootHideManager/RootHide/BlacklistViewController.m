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

@interface BlacklistViewController () <UIGestureRecognizerDelegate> {
    UISearchController *searchController;
    NSArray *applications;
    NSArray *appsArray;
    
    NSMutableArray* filteredApps;
    BOOL isFiltered;
    
    BOOL blacklistDisabled;
    BOOL detectionExpanded;
    CGFloat lastLayoutWidth;
}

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
    NSString* searchText = searchController.searchBar.text;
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
    self.definesPresentationContext = YES;
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    
    [self setTitle:Localized(@"Blacklist")];
    
    self->blacklistDisabled = [[AppDelegate getDefaultsForKey:@"blacklistDisabled"] boolValue];
    detectionExpanded = NO;
    
    isFiltered = false;
    
    searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
    searchController.searchBar.delegate = self;
    searchController.searchBar.placeholder = Localized(@"name or identifier");
    searchController.obscuresBackgroundDuringPresentation = NO;
    searchController.searchBar.tintColor = RHTheme.accentColor;
    searchController.searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleBottomMargin;
    self.navigationItem.searchController = searchController;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    
    UIRefreshControl *refreshControl = [[UIRefreshControl alloc] init];
    refreshControl.tintColor = RHTheme.secondaryTextColor;
    [refreshControl addTarget:self action:@selector(manualRefresh) forControlEvents:UIControlEventValueChanged];
    self.tableView.refreshControl = refreshControl;
    
    self->applications = [self updateData];
    self->appsArray = [self sortAppList:YES];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(autoRefresh)
                                          name:UIApplicationWillEnterForegroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(detectionDidChange:)
                                                  name:RHDetectionDidChangeNotification object:nil];
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (void)startRefresh:(BOOL)resort {
    [self.tableView.refreshControl beginRefreshing];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSArray* newData = [self updateData];
        dispatch_async(dispatch_get_main_queue(), ^{
            self->applications = newData;
            self->appsArray = [self sortAppList:resort];
            [self reloadSearch];
            [self.tableView reloadData];
            [self.tableView.refreshControl endRefreshing];
        });
    });
}

- (void)manualRefresh {
    [self startRefresh:YES];
}

- (void)autoRefresh {
    [self startRefresh:NO];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView.refreshControl beginRefreshing];
    [self.tableView.refreshControl endRefreshing];
    [self refreshDetectionHeader];
    [self refreshSpinlockFooter];
}

- (NSArray*)sortAppList:(BOOL)sortWithStatus {
    NSArray *result = nil;
    
    if(sortWithStatus)
    {
        NSMutableDictionary* appconfig = [AppDelegate getDefaultsForKey:@"appconfig"];
        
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

- (UIImage *)imageWithImage:(UIImage *)image scaledToSize:(CGSize)newSize {
    UIGraphicsBeginImageContextWithOptions(newSize, NO, 0.0);
    [image drawInRect:CGRectMake(0, 0, newSize.width, newSize.height)];
    UIImage *newImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return newImage;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"Cell"];
    
    RHMInstalledAppInfo* app = isFiltered? filteredApps[indexPath.row] : appsArray[indexPath.row];
    
    UIImage *image = app.icon;
    cell.imageView.image = [self imageWithImage:image scaledToSize:CGSizeMake(38, 38)];
    cell.imageView.layer.cornerRadius = 9;
    cell.imageView.layer.cornerCurve = kCACornerCurveContinuous;
    cell.imageView.clipsToBounds = YES;
    
    cell.textLabel.text = app.name;
    cell.detailTextLabel.text = app.bundleIdentifier;
    cell.textLabel.font = [RHTheme fontOfSize:17 weight:UIFontWeightRegular textStyle:UIFontTextStyleBody];
    cell.textLabel.textColor = RHTheme.textColor;
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.detailTextLabel.font = [RHTheme fontOfSize:13 weight:UIFontWeightRegular textStyle:UIFontTextStyleSubheadline];
    cell.detailTextLabel.textColor = RHTheme.secondaryTextColor;
    cell.detailTextLabel.adjustsFontForContentSizeCategory = YES;
    
    UISwitch *theSwitch = [[UISwitch alloc] init];
    theSwitch.onTintColor = RHTheme.accentFillColor;
    
    NSMutableDictionary* appconfig = [AppDelegate getDefaultsForKey:@"appconfig"];
    [theSwitch setOn:[[appconfig objectForKey:app.bundleIdentifier] boolValue]];
    [theSwitch addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    
    if(blacklistDisabled) {
        //theSwitch.enabled = NO;
        [theSwitch setOn:NO];
    }
    
    cell.accessoryView = theSwitch;
    
    UILongPressGestureRecognizer *gest = [[UILongPressGestureRecognizer alloc]
                                          initWithTarget:self action:@selector(cellLongPress:)];
    [cell.contentView addGestureRecognizer:gest];
    gest.view.tag = indexPath.row | indexPath.section<<32;
    gest.minimumPressDuration = 1;
    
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

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 64; }

- (void)cellLongPress:(UIGestureRecognizer *)recognizer
{
    if (recognizer.state == UIGestureRecognizerStateBegan)
    {
        long tag = recognizer.view.tag;
        NSIndexPath* indexPath = [NSIndexPath indexPathForRow:tag&0xFFFFFFFF inSection:tag>>32];
        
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
    // https://stackoverflow.com/questions/31063571/getting-indexpath-from-switch-on-uitableview
    UISwitch *switchInCell = (UISwitch *)sender;
    
    CGPoint pos = [switchInCell convertPoint:switchInCell.bounds.origin toView:self.tableView];
    NSIndexPath *indexPath = [self.tableView indexPathForRowAtPoint:pos];
    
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
    
    NSMutableDictionary* appconfig = [AppDelegate getDefaultsForKey:@"appconfig"];
    if(!appconfig) appconfig = [[NSMutableDictionary alloc] init];
    [appconfig setObject:@(switchInCell.on) forKey:app.bundleIdentifier];
    [AppDelegate setDefaults:appconfig forKey:@"appconfig"];
    
    void killAllForBundle(const char* bundlePath);
    killAllForBundle(app.bundleURL.path.UTF8String);
    
}
@end
