#include "app_blocker.h"

#include "core/config/engine.h"
#include "core/object/class_db.h"

#import "app_blocker-Swift.h"

static const int USAGE_HIDDEN_BY_APPLE = -1;
static AppBlocker *app_blocker_singleton = nullptr;

static NSString *to_ns(const String &p_value) {
	return [NSString stringWithUTF8String:p_value.utf8().get_data()];
}

void AppBlocker::_bind_methods() {
	ClassDB::bind_method(D_METHOD("isSupported"), &AppBlocker::isSupported);
	ClassDB::bind_method(D_METHOD("hasPermissions"), &AppBlocker::hasPermissions);
	ClassDB::bind_method(D_METHOD("requestPermissions"), &AppBlocker::requestPermissions);
	ClassDB::bind_method(D_METHOD("selectedCount"), &AppBlocker::selectedCount);
	ClassDB::bind_method(D_METHOD("pickApps", "texts_json"), &AppBlocker::pickApps);
	ClassDB::bind_method(D_METHOD("setMode", "mode"), &AppBlocker::setMode);
	ClassDB::bind_method(D_METHOD("setDailyLimit", "minutes", "texts_json"), &AppBlocker::setDailyLimit);
	ClassDB::bind_method(D_METHOD("usedMinutesToday"), &AppBlocker::usedMinutesToday);
	ClassDB::bind_method(D_METHOD("startBlocking", "windows_json", "texts_json"), &AppBlocker::startBlocking);
	ClassDB::bind_method(D_METHOD("stopBlocking"), &AppBlocker::stopBlocking);
	ClassDB::bind_method(D_METHOD("showUsageReport", "texts_json"), &AppBlocker::showUsageReport);
	ADD_SIGNAL(MethodInfo("selection_changed", PropertyInfo(Variant::INT, "count")));
	ADD_SIGNAL(MethodInfo("permissions_changed"));
}

bool AppBlocker::isSupported() {
	return [AppBlockerBridge isSupported];
}

bool AppBlocker::hasPermissions() {
	return [AppBlockerBridge hasPermissions];
}

void AppBlocker::requestPermissions() {
	[AppBlockerBridge requestPermissions:^{
		call_deferred("emit_signal", "permissions_changed");
	}];
}

int AppBlocker::selectedCount() {
	return (int)[AppBlockerBridge selectedCount];
}

void AppBlocker::pickApps(String p_texts_json) {
	[AppBlockerBridge pickApps:to_ns(p_texts_json) done:^(NSInteger count) {
		call_deferred("emit_signal", "selection_changed", (int)count);
	}];
}

void AppBlocker::setMode(String p_mode) {
	[AppBlockerBridge setMode:to_ns(p_mode)];
}

void AppBlocker::setDailyLimit(int p_minutes, String p_texts_json) {
	[AppBlockerBridge setDailyLimit:p_minutes textsJson:to_ns(p_texts_json)];
}

int AppBlocker::usedMinutesToday() {
	return USAGE_HIDDEN_BY_APPLE;
}

void AppBlocker::startBlocking(String p_windows_json, String p_texts_json) {
	[AppBlockerBridge startBlocking:to_ns(p_windows_json) textsJson:to_ns(p_texts_json)];
}

void AppBlocker::stopBlocking() {
	[AppBlockerBridge stopBlocking];
}

void AppBlocker::showUsageReport(String p_texts_json) {
	[AppBlockerBridge showUsageReport:to_ns(p_texts_json)];
}

void app_blocker_init() {
	app_blocker_singleton = memnew(AppBlocker);
	Engine::get_singleton()->add_singleton(Engine::Singleton("AppBlocker", app_blocker_singleton));
}

void app_blocker_deinit() {
	if (app_blocker_singleton) {
		memdelete(app_blocker_singleton);
		app_blocker_singleton = nullptr;
	}
}
