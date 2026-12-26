package ui {

	import config.SettingsStore;

	import flash.display.DisplayObject;
	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.events.MouseEvent;
	import flash.geom.Point;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;
	import flash.utils.getTimer;

	import runtime.AQWBridge;

	/**
	 * Complete in-game mobile Touch HUD with drag-and-drop Layout Editor,
	 * snap-to-grid, per-widget scaling, and floating Artix Launcher Pill.
	 */
	public class TouchHUD extends Sprite {

		private static const GRID_STEP:int = 16;

		public var onOpenDrawer:Function; // function():void
		public var onLayoutDone:Function; // function():void

		private var _bridge:AQWBridge;
		private var _supportsCombatHUD:Boolean = false;

		private var _gridOverlay:Sprite;
		private var _editBanner:Sprite;

		private var _joystick:VirtualJoystick;
		private var _skillOverlay:SkillOverlay;
		private var _shortcutBar:ShortcutBar;
		private var _floatingPill:Sprite;
		private var _fpsLabel:TextField;

		private var _editMode:Boolean = false;
		private var _selectedWidget:Object;
		private var _widgets:Array = [];
		private var _dragWidget:Object;
		private var _dragOffset:Point = new Point();

		private var _frameCount:int = 0;
		private var _lastFpsTick:int = 0;

		public function TouchHUD(bridge:AQWBridge) {
			_bridge = bridge;
			mouseEnabled = false;

			buildGridAndEditBanner();
			buildWidgets();
			registerWidgets();
			loadSavedLayouts();
			applyPreferences();

			addEventListener(Event.ENTER_FRAME, onTickFPS, false, 0, true);
		}

		public function setGameMode(supportsCombatHUD:Boolean):void {
			_supportsCombatHUD = supportsCombatHUD;
			if (_editMode) {
				setEditMode(false);
			}
			applyPreferences();
		}

		public function applyPreferences():void {
			var opacity:Number = SettingsStore.getNumber(SettingsStore.KEY_HUD_OPACITY, 0.85);
			var showJoy:Boolean = _supportsCombatHUD && SettingsStore.getBool(SettingsStore.KEY_SHOW_JOYSTICK, true);
			var showSkills:Boolean = _supportsCombatHUD && SettingsStore.getBool(SettingsStore.KEY_SHOW_SKILL_PADS, true);
			var showShortcuts:Boolean = _supportsCombatHUD && SettingsStore.getBool(SettingsStore.KEY_SHOW_SHORTCUTS, true);
			var showFps:Boolean = SettingsStore.getBool(SettingsStore.KEY_SHOW_FPS_PILL, true);

			_joystick.visible = showJoy;
			_joystick.alpha = opacity;

			_skillOverlay.visible = showSkills;
			_skillOverlay.alpha = opacity;
			_skillOverlay.setStyle(SettingsStore.getInt(SettingsStore.KEY_SKILL_STYLE, SettingsStore.SKILL_STYLE_INFINITY));

			_shortcutBar.visible = showShortcuts;
			_shortcutBar.alpha = opacity;

			_floatingPill.visible = true;
			_fpsLabel.visible = showFps;
		}

		public function setEditMode(enabled:Boolean):void {
			_editMode = enabled;
			_gridOverlay.visible = enabled;
			_editBanner.visible = enabled;

			_joystick.editLocked = enabled;
			_skillOverlay.editLocked = enabled;
			_shortcutBar.editLocked = enabled;

			if (enabled) {
				_joystick.releaseInput();
				drawGrid();
				highlightWidgets(true);
			} else {
				_dragWidget = null;
				_selectedWidget = null;
				highlightWidgets(false);
				saveAllLayouts();
				if (onLayoutDone != null) {
					onLayoutDone();
				}
			}
		}

		public function get isEditMode():Boolean {
			return _editMode;
		}

		public function resetLayouts():void {
			SettingsStore.clearWidgetLayouts();
			for (var i:int = 0; i < _widgets.length; i++) {
				var w:Object = _widgets[i];
				w.target.x = w.defX;
				w.target.y = w.defY;
				w.target.scaleX = w.defScale;
				w.target.scaleY = w.defScale;
			}
			if (_editMode) {
				highlightWidgets(true);
			}
		}

		private function buildGridAndEditBanner():void {
			_gridOverlay = new Sprite();
			_gridOverlay.visible = false;
			_gridOverlay.mouseEnabled = true;
			addChild(_gridOverlay);

			_editBanner = new Sprite();
			_editBanner.visible = false;
			Theme.drawRoundedCard(_editBanner.graphics, 210, 12, 540, 44, 22, 0x0C111C, 0.94, Theme.ACCENT_GOLD, 0.9, 1.5);

			var info:TextField = Theme.createText("EDIT HUD — Drag controls, tap to select, then resize or Save", 12, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 310);
			info.x = 228;
			info.y = 26;
			_editBanner.addChild(info);

			var minusBtn:Sprite = Theme.createPillButton("−", 32, 28, Theme.BG_ELEVATED, Theme.TEXT_PRIMARY, 16, Theme.BORDER_SUBTLE, 0.9);
			minusBtn.x = 548;
			minusBtn.y = 20;
			minusBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void { adjustSelectedScale(-0.1); });
			_editBanner.addChild(minusBtn);

			var plusBtn:Sprite = Theme.createPillButton("+", 32, 28, Theme.BG_ELEVATED, Theme.TEXT_PRIMARY, 16, Theme.BORDER_SUBTLE, 0.9);
			plusBtn.x = 586;
			plusBtn.y = 20;
			plusBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void { adjustSelectedScale(0.1); });
			_editBanner.addChild(plusBtn);

			var resetBtn:Sprite = Theme.createPillButton("Reset", 58, 28, Theme.BG_ELEVATED, Theme.ACCENT_GOLD, 11, Theme.ACCENT_GOLD, 0.6);
			resetBtn.x = 626;
			resetBtn.y = 20;
			resetBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void { resetLayouts(); });
			_editBanner.addChild(resetBtn);

			var doneBtn:Sprite = Theme.createPillButton("Done", 54, 28, Theme.ACCENT_CRIMSON, 0xFFFFFF, 11, Theme.ACCENT_GOLD, 0.7);
			doneBtn.x = 690;
			doneBtn.y = 20;
			doneBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void { setEditMode(false); });
			_editBanner.addChild(doneBtn);

			addChild(_editBanner);
		}

		private function buildWidgets():void {
			// Virtual Joystick (bottom-left inside safe area)
			_joystick = new VirtualJoystick();
			_joystick.onMoveTick = function (dx:Number, dy:Number):Boolean {
				return _bridge.updateJoystickWalk(dx, dy);
			};
			_joystick.onStop = function ():void {
				_bridge.stopWalking();
			};
			addChild(_joystick);

			// Skill Pad Cluster (bottom-right inside safe area)
			_skillOverlay = new SkillOverlay();
			_skillOverlay.onSkillTap = function (slot:int):void {
				_bridge.triggerSkill(slot);
			};
			addChild(_skillOverlay);

			// Quick Shortcut Strip (top-center)
			_shortcutBar = new ShortcutBar();
			_shortcutBar.onAction = handleShortcutAction;
			addChild(_shortcutBar);

			// Floating Artix Launcher Pill (top-left inside iPhone safe area)
			_floatingPill = new Sprite();
			_floatingPill.buttonMode = true;
			_floatingPill.mouseChildren = false;
			Theme.drawRoundedCard(_floatingPill.graphics, 0, 0, 88, 32, 16, 0x0C111C, 0.86, Theme.ACCENT_GOLD, 0.85, 1.4);

			var crest:Sprite = Theme.createEmblem(20);
			crest.x = 7;
			crest.y = 6;
			_floatingPill.addChild(crest);

			var menuTxt:TextField = Theme.createText("ARTIX", 10, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 48);
			menuTxt.x = 31;
			menuTxt.y = 5;
			_floatingPill.addChild(menuTxt);

			_fpsLabel = Theme.createText("30 FPS", 8, Theme.ACCENT_GOLD, true, TextFormatAlign.LEFT, 48);
			_fpsLabel.x = 31;
			_fpsLabel.y = 17;
			_floatingPill.addChild(_fpsLabel);

			_floatingPill.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (_editMode) {
					return;
				}
				e.stopImmediatePropagation();
				if (onOpenDrawer != null) {
					onOpenDrawer();
				}
			}, false, 0, true);
			addChild(_floatingPill);
		}

		private function registerWidgets():void {
			_widgets = [
				{ id: "joystick",  target: _joystick,     defX: Theme.SAFE_MARGIN_X + 68, defY: 392, defScale: 1.0 },
				{ id: "skills",    target: _skillOverlay, defX: 760,                      defY: 386, defScale: 1.0 },
				{ id: "shortcuts", target: _shortcutBar,  defX: 315,                      defY: 14,  defScale: 1.0 },
				{ id: "pill",      target: _floatingPill, defX: Theme.SAFE_MARGIN_X,      defY: 14,  defScale: 1.0 }
			];

			for (var i:int = 0; i < _widgets.length; i++) {
				bindDraggable(_widgets[i]);
			}
		}

		private function bindDraggable(w:Object):void {
			var target:Sprite = w.target as Sprite;
			target.addEventListener(MouseEvent.MOUSE_DOWN, function (e:MouseEvent):void {
				if (!_editMode) {
					return;
				}
				e.stopImmediatePropagation();
				_selectedWidget = w;
				_dragWidget = w;
				_dragOffset.x = target.x - mouseX;
				_dragOffset.y = target.y - mouseY;
				highlightWidgets(true);
				stage.addEventListener(MouseEvent.MOUSE_MOVE, onEditDragMove, false, 0, true);
				stage.addEventListener(MouseEvent.MOUSE_UP, onEditDragUp, false, 0, true);
			}, false, 0, true);
		}

		private function onEditDragMove(e:MouseEvent):void {
			if (!_editMode || _dragWidget == null) {
				return;
			}
			var nx:Number = mouseX + _dragOffset.x;
			var ny:Number = mouseY + _dragOffset.y;

			if (SettingsStore.getBool(SettingsStore.KEY_SNAP_TO_GRID, true)) {
				nx = Math.round(nx / GRID_STEP) * GRID_STEP;
				ny = Math.round(ny / GRID_STEP) * GRID_STEP;
			}

			nx = Math.max(16, Math.min(Theme.LOGICAL_WIDTH - 24, nx));
			ny = Math.max(12, Math.min(Theme.LOGICAL_HEIGHT - 24, ny));

			_dragWidget.target.x = nx;
			_dragWidget.target.y = ny;
		}

		private function onEditDragUp(e:MouseEvent):void {
			_dragWidget = null;
			if (stage != null) {
				stage.removeEventListener(MouseEvent.MOUSE_MOVE, onEditDragMove);
				stage.removeEventListener(MouseEvent.MOUSE_UP, onEditDragUp);
			}
		}

		private function adjustSelectedScale(delta:Number):void {
			if (_selectedWidget == null) {
				return;
			}
			var s:Number = _selectedWidget.target.scaleX + delta;
			s = Math.max(0.65, Math.min(1.5, Math.round(s * 10) / 10));
			_selectedWidget.target.scaleX = s;
			_selectedWidget.target.scaleY = s;
		}

		private function drawGrid():void {
			var g:Graphics = _gridOverlay.graphics;
			g.clear();
			g.beginFill(0x05080F, 0.45);
			g.drawRect(0, 0, Theme.LOGICAL_WIDTH, Theme.LOGICAL_HEIGHT);
			g.endFill();

			if (SettingsStore.getBool(SettingsStore.KEY_SNAP_TO_GRID, true)) {
				g.lineStyle(1, 0x38BDF8, 0.14);
				for (var gx:int = GRID_STEP; gx < Theme.LOGICAL_WIDTH; gx += GRID_STEP * 2) {
					g.moveTo(gx, 0);
					g.lineTo(gx, Theme.LOGICAL_HEIGHT);
				}
				for (var gy:int = GRID_STEP; gy < Theme.LOGICAL_HEIGHT; gy += GRID_STEP * 2) {
					g.moveTo(0, gy);
					g.lineTo(Theme.LOGICAL_WIDTH, gy);
				}
			}
		}

		private function highlightWidgets(active:Boolean):void {
			for (var i:int = 0; i < _widgets.length; i++) {
				var w:Object = _widgets[i];
				var d:DisplayObject = w.target as DisplayObject;
				if (active) {
					d.alpha = (w == _selectedWidget) ? 1.0 : 0.78;
				} else {
					d.alpha = (w.id == "pill") ? 1.0 : SettingsStore.getNumber(SettingsStore.KEY_HUD_OPACITY, 0.85);
				}
			}
		}

		private function loadSavedLayouts():void {
			for (var i:int = 0; i < _widgets.length; i++) {
				var w:Object = _widgets[i];
				var saved:Object = SettingsStore.loadWidgetLayout(w.id);
				if (saved != null) {
					w.target.x = Number(saved.x);
					w.target.y = Number(saved.y);
					var sc:Number = Number(saved.scale);
					if (!isNaN(sc) && sc >= 0.5 && sc <= 2.0) {
						w.target.scaleX = sc;
						w.target.scaleY = sc;
					}
				} else {
					w.target.x = w.defX;
					w.target.y = w.defY;
					w.target.scaleX = w.defScale;
					w.target.scaleY = w.defScale;
				}
			}
		}

		private function saveAllLayouts():void {
			for (var i:int = 0; i < _widgets.length; i++) {
				var w:Object = _widgets[i];
				SettingsStore.saveWidgetLayout(w.id, w.target.x, w.target.y, w.target.scaleX);
			}
		}

		private function handleShortcutAction(actionId:String):void {
			switch (actionId) {
				case "target":
					_bridge.targetNextMonster();
					break;
				case "rest":
					_bridge.triggerRest();
					break;
				case "inv":
					_bridge.toggleInventory();
					break;
				case "quest":
					_bridge.toggleQuests();
					break;
				case "map":
					_bridge.toggleMap();
					break;
				case "chat":
					_bridge.summonChatKeyboard();
					break;
			}
		}

		private function onTickFPS(e:Event):void {
			_frameCount++;
			var now:int = getTimer();
			if (now - _lastFpsTick >= 1000) {
				var fps:int = Math.round((_frameCount * 1000) / Math.max(1, now - _lastFpsTick));
				_fpsLabel.text = fps + " FPS";
				_frameCount = 0;
				_lastFpsTick = now;

				if (_supportsCombatHUD && SettingsStore.getBool(SettingsStore.KEY_HIDE_PLAYERS, false)) {
					_bridge.applyHideOtherPlayers();
				}
			}
		}

	}

}
