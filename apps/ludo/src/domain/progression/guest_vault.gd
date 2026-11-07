class_name GuestVault
## The Guest Vault (spec section 0): a guest has no wallet, so a vs-computer win
## puts its coins here on the phone instead. When the guest makes an account the
## vault is paid in once, up to 10,000 (server claim_vault). Claiming it does not
## count towards the 25 paid games a day.

const CLAIM_CAP := 10000


static func deposit(profile: Profile, coins: int) -> Profile:
	var next := profile.copy()
	next.vault_coins = mini(CLAIM_CAP, next.vault_coins + maxi(0, coins))
	return next


## Moves the vault into the wallet, once per account.
static func claim(profile: Profile) -> Profile:
	if profile.vault_claimed:
		return null
	var next := profile.copy()
	next.coins += mini(CLAIM_CAP, next.vault_coins)
	next.vault_coins = 0
	next.vault_claimed = true
	return next
