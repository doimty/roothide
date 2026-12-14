#import <UIKit/UIKit.h>
#include "roothide.h"

extern NSString *const RHDetectionDidChangeNotification;

@interface RHDetectionCenter : NSObject
+ (instancetype)shared;
@property (readonly) NSArray<NSDictionary<NSString *, NSString *> *> *items;
- (void)addItemWithTitle:(NSString *)title detail:(NSString *)detail;
@property (nonatomic) BOOL dismissedThisLaunch;
+ (BOOL)cardEnabled;
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>

@property (strong, nonatomic) UIWindow *window;

+ (id)getDefaultsForKey:(NSString*)value;
+ (void)setDefaults:(NSObject*)value forKey:(NSString*)key;

+ (void)showAlert:(UIAlertController*)alert;
+ (void)showMessage:(NSString*)msg title:(NSString*)title;

@end

#define Localized(x) NSLocalizedString(x,nil)

