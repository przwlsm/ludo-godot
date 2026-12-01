extends Control
## Board Themes: every theme as a compact tile (two to a row), filtered by
## All, Owned or For sale. A tile's View opens the theme full screen on a
## sample board before buying; Use switches to it; its price buys it (a theme
## just bought goes on at once). Layout and taps only: App decides what is
## owned and the Billing port does the buying.

const FILTERS := ["All", "Owned", "For sale"]
enum { ALL, OWNED, FOR_SALE }

var _frame: HubFrame
var _back_to := App.MARKET
var _tabs: SegmentedTabs
var _grid: GridContainer
var _empty: Label
var _cards: Array[ThemeCard] = []
var _themes_by_product := {}
var _applied := {}  # themes switched on after buying, once
var _preview: ThemePreview
var _sheet: Sheet


func setup(params: Dictionary) -> void:
	var back: Variant = params.get("back", "")
	if back is String and App.SCREENS.has(back):
		_back_to = back


func _ready() -> void:
	_frame = HubFrame.new("Themes", "", true)
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	var intro := UiTheme.label("Dress your puzzles. Tap View to see a theme on a board before you choose it.", Fonts.SMALL, Palette.INK_SOFT, false, 600)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_frame.body.add_child(intro)
	_tabs = SegmentedTabs.new(PackedStringArray(FILTERS))
	_tabs.changed.connect(func(_index: int) -> void: _show_filter())
	_frame.body.add_child(_tabs)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	_frame.body.add_child(_grid)
	for entry: Dictionary in App.theme_shelf():
		var theme: BoardTheme = entry.theme
		var product: ProductInfo = entry.product
		var card := ThemeCard.new(theme, product)
		if product != null:
			_themes_by_product[product.id] = theme
			card.buy.connect(_buy.bind(product))
		card.use.connect(_use_theme.bind(theme))
		card.preview.connect(_show_preview.bind(theme, product))
		_cards.append(card)
		_grid.add_child(card)
	_empty = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_frame.body.add_child(_empty)
	_show_filter()
	_frame.rise_in()
	App.entitlements.changed.connect(_on_entitlements)


func _exit_tree() -> void:
	if App.entitlements.changed.is_connected(_on_entitlements):
		App.entitlements.changed.disconnect(_on_entitlements)


func go_back() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.close()
		return
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
		return
	if _frame.close_sheet():
		return
	App.router.go(_back_to)


## Shows the tiles the chosen filter keeps, and the counts on the tabs.
func _show_filter() -> void:
	var owned := 0
	var shown := 0
	for card in _cards:
		var mine := App.can_use_theme(card.board_theme)
		owned += 1 if mine else 0
		card.visible = _tabs.selected == ALL or (_tabs.selected == OWNED) == mine
		shown += 1 if card.visible else 0
	_tabs.set_counts(PackedInt32Array([_cards.size(), owned, _cards.size() - owned]))
	_empty.visible = shown == 0
	_empty.text = "You own every theme. New ones will appear here." if _tabs.selected == FOR_SALE else "No themes here yet."


func _use_theme(theme: BoardTheme) -> void:
	App.preferences.set_value("board_theme", theme.name)
	UiFeedback.reward()
	_refresh()


func _refresh() -> void:
	for card in _cards:
		card.refresh()
	if _preview != null and is_instance_valid(_preview):
		_preview.refresh()
	_show_filter()


## A tile's View: the theme full screen, moving, on a sample board.
func _show_preview(theme: BoardTheme, product: ProductInfo) -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = ThemePreview.new(theme, product)
	_preview.use.connect(_use_theme.bind(theme))
	if product != null:
		_preview.buy.connect(_buy.bind(product))
	add_child(_preview)


func _buy(product: ProductInfo) -> void:
	if not App.billing.is_available():
		_sheet = MarketClosed.show(self)
		return
	App.billing.purchase(product.id)


## A purchase landed: a theme just bought goes on at once.
func _on_entitlements() -> void:
	for product_id: String in _themes_by_product:
		var theme: BoardTheme = _themes_by_product[product_id]
		if App.entitlements.owns(product_id) and App.preferences.text("board_theme") != theme.name and not _applied.has(product_id):
			_applied[product_id] = true
			_use_theme(theme)
	_refresh()
