class_name RewardedAds
extends RefCounted
## Port: rewarded video ads (spec §8: rewarded first, always the player's
## choice). The composition root picks the adapter: AdMob on a real build
## once its plugin is set up, a demo in debug builds, and this base class
## (no ads) otherwise. Callers `await` show_ad.


## True when an ad can be shown right now (loaded, network up).
func available() -> bool:
	return false


## Shows an ad for `placement` ("double_acorns", "double_gift", "lamp").
## True only when the player watched it to the end and earned the reward.
func show_ad(_placement: String) -> bool:
	return false
