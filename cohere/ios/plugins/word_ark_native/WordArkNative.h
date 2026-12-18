#ifndef WORD_ARK_NATIVE_H
#define WORD_ARK_NATIVE_H

#include "core/object/object.h"
#include "core/string/ustring.h"

class WordArkNative : public Object {
	GDCLASS(WordArkNative, Object);

	static WordArkNative *instance;

protected:
	static void _bind_methods();

public:
	static WordArkNative *get_singleton();

	bool is_reduce_motion_enabled();
	bool get_voice_over_enabled();
	float get_preferred_content_size_scale();

	void impact(const String &style);
	void notification_feedback(const String &kind);

	void request_notification_permission();
	void schedule_notification(const String &notif_id, const String &title, const String &body, int64_t fire_unix, const String &category);
	void cancel_notification(const String &notif_id);
	void cancel_all_notifications();

	WordArkNative();
	~WordArkNative();
};

void word_ark_native_init();
void word_ark_native_deinit();

#endif // WORD_ARK_NATIVE_H
