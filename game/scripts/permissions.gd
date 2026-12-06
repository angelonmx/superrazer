class_name AppPermissions
extends RefCounted
## Runtime permissions the game asks for: notifications and installing updates.
## On Android the game asks at startup and from the PERMISSIONS settings section until
## both are granted. Everywhere else both count as granted.


static func notifications_granted() -> bool:
	if OS.get_name() != "Android":
		return true
	return OS.get_granted_permissions().has("android.permission.POST_NOTIFICATIONS")


## Shows Android's own permission dialog for the permissions declared in the manifest
## (notifications). Returns true when there was nothing left to ask.
static func request_notifications() -> bool:
	if OS.get_name() != "Android":
		return true
	if notifications_granted():
		return true
	return OS.request_permissions()


static func install_updates_granted() -> bool:
	if OS.get_name() != "Android":
		return true
	return Updates.can_install_packages()


static func open_install_settings() -> bool:
	return Updates.open_install_settings()


## True when both permissions are in place.
static func all_granted() -> bool:
	return notifications_granted() and install_updates_granted()
