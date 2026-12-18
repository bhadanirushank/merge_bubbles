#import "WordArkNative.h"
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#include "core/config/engine.h"

WordArkNative *WordArkNative::instance = nullptr;

WordArkNative::WordArkNative() {
	instance = this;
}

WordArkNative::~WordArkNative() {
	if (instance == this) {
		instance = nullptr;
	}
}

WordArkNative *WordArkNative::get_singleton() {
	if (instance == nullptr) {
		instance = memnew(WordArkNative);
	}
	return instance;
}

bool WordArkNative::is_reduce_motion_enabled() {
	return UIAccessibilityIsReduceMotionEnabled();
}

bool WordArkNative::get_voice_over_enabled() {
	return UIAccessibilityIsVoiceOverRunning();
}

float WordArkNative::get_preferred_content_size_scale() {
	UIContentSizeCategory cat = [UIApplication sharedApplication].preferredContentSizeCategory;
	if ([cat isEqualToString:UIContentSizeCategoryAccessibilityExtraExtraExtraLarge] ||
		[cat isEqualToString:UIContentSizeCategoryAccessibilityExtraExtraLarge] ||
		[cat isEqualToString:UIContentSizeCategoryAccessibilityExtraLarge] ||
		[cat isEqualToString:UIContentSizeCategoryAccessibilityLarge] ||
		[cat isEqualToString:UIContentSizeCategoryExtraExtraExtraLarge]) {
		return 1.3f;
	}
	if ([cat isEqualToString:UIContentSizeCategoryExtraExtraLarge] ||
		[cat isEqualToString:UIContentSizeCategoryExtraLarge]) {
		return 1.15f;
	}
	return 1.0f;
}

void WordArkNative::impact(const String &style) {
	UIImpactFeedbackStyle uiStyle = UIImpactFeedbackStyleLight;
	if (style == "medium") {
		uiStyle = UIImpactFeedbackStyleMedium;
	} else if (style == "heavy") {
		uiStyle = UIImpactFeedbackStyleHeavy;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:uiStyle];
		[gen prepare];
		[gen impactOccurred];
	});
}

void WordArkNative::notification_feedback(const String &kind) {
	UINotificationFeedbackType fType = UINotificationFeedbackTypeSuccess;
	if (kind == "warning") {
		fType = UINotificationFeedbackTypeWarning;
	} else if (kind == "error") {
		fType = UINotificationFeedbackTypeError;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		UINotificationFeedbackGenerator *gen = [[UINotificationFeedbackGenerator alloc] init];
		[gen prepare];
		[gen notificationOccurred:fType];
	});
}

void WordArkNative::request_notification_permission() {
	UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
	[center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
						  completionHandler:^(BOOL granted, NSError * _Nullable error) {
		(void)granted;
		(void)error;
	}];
}

void WordArkNative::schedule_notification(const String &notif_id, const String &title, const String &body, int64_t fire_unix, const String &category) {
	NSString *nsId = [NSString stringWithUTF8String:notif_id.utf8().get_data()];
	NSString *nsTitle = [NSString stringWithUTF8String:title.utf8().get_data()];
	NSString *nsBody = [NSString stringWithUTF8String:body.utf8().get_data()];
	NSString *nsCat = [NSString stringWithUTF8String:category.utf8().get_data()];

	UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
	content.title = nsTitle;
	content.body = nsBody;
	content.sound = [UNNotificationSound defaultSound];
	content.categoryIdentifier = nsCat;

	NSTimeInterval delay = MAX(1.0, (double)fire_unix - [[NSDate date] timeIntervalSince1970]);
	UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:delay repeats:NO];
	UNNotificationRequest *req = [UNNotificationRequest requestWithIdentifier:nsId content:content trigger:trigger];
	[[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:req withCompletionHandler:nil];
}

void WordArkNative::cancel_notification(const String &notif_id) {
	NSString *nsId = [NSString stringWithUTF8String:notif_id.utf8().get_data()];
	[[UNUserNotificationCenter currentNotificationCenter] removePendingNotificationRequestsWithIdentifiers:@[nsId]];
}

void WordArkNative::cancel_all_notifications() {
	[[UNUserNotificationCenter currentNotificationCenter] removeAllPendingNotificationRequests];
}

void WordArkNative::_bind_methods() {
	ClassDB::bind_method(D_METHOD("isReduceMotionEnabled"), &WordArkNative::is_reduce_motion_enabled);
	ClassDB::bind_method(D_METHOD("getVoiceOverEnabled"), &WordArkNative::get_voice_over_enabled);
	ClassDB::bind_method(D_METHOD("getPreferredContentSizeScale"), &WordArkNative::get_preferred_content_size_scale);
	ClassDB::bind_method(D_METHOD("impact", "style"), &WordArkNative::impact);
	ClassDB::bind_method(D_METHOD("notification", "kind"), &WordArkNative::notification_feedback);
	ClassDB::bind_method(D_METHOD("requestNotificationPermission"), &WordArkNative::request_notification_permission);
	ClassDB::bind_method(D_METHOD("scheduleNotification", "id", "title", "body", "fire_unix", "category"), &WordArkNative::schedule_notification);
	ClassDB::bind_method(D_METHOD("cancelNotification", "id"), &WordArkNative::cancel_notification);
	ClassDB::bind_method(D_METHOD("cancelAllNotifications"), &WordArkNative::cancel_all_notifications);
}

void word_ark_native_init() {
	Engine::get_singleton()->add_singleton(Engine::Singleton("WordArkNative", WordArkNative::get_singleton()));
}

void word_ark_native_deinit() {
	if (WordArkNative *s = WordArkNative::get_singleton()) {
		Engine::get_singleton()->remove_singleton("WordArkNative");
		memdelete(s);
	}
}
