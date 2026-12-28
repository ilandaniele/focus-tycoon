#pragma once

#include "core/object/object.h"

class AppBlocker : public Object {
	GDCLASS(AppBlocker, Object);

protected:
	static void _bind_methods();

public:
	bool isSupported();
	bool hasPermissions();
	void requestPermissions();
	int selectedCount();
	void pickApps(String p_texts_json);
	void setMode(String p_mode);
	void setDailyLimit(int p_minutes, String p_texts_json);
	int usedMinutesToday();
	void startBlocking(String p_windows_json, String p_texts_json);
	void stopBlocking();
	void showUsageReport(String p_texts_json);
};

void app_blocker_init();
void app_blocker_deinit();
