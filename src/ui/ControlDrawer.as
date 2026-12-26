package ui {

	import config.GameCatalog;
	import config.GameEntry;
	import config.SettingsStore;

	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.events.MouseEvent;
	import flash.system.Capabilities;
	import flash.system.System;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;

	import util.Logger;

	/**
	 * Slide-over native Control & Settings Drawer accessible from both the Launcher Hub
	 * and inside any active game via the floating Artix Pill.
	 */
	public class ControlDrawer extends Sprite {

		public var onReturnToHub:Function;      // function():void
		public var onReloadGame:Function;       // function():void
		public var onClearCache:Function;       // function():void
		public var onSettingsChanged:Function;  // function():void
		public var onStartEditLayout:Function;  // function():void
		public var onResetLayout:Function;      // function():void
		public var onToggleHidePlayers:Function;// function(hide:Boolean):void

		private static const PANEL_W:Number = 430;
		private static const PANEL_H:Number = Theme.LOGICAL_HEIGHT - 24;

		private var _backdrop:Sprite;
		private var _panel:Sprite;
		private var _tabContainer:Sprite;
		private var _contentContainer:Sprite;

		private var _activeTab:String = "launcher";
		private var _inGame:Boolean = false;
		private var _activeGameName:String = "Launcher Hub";

		public function ControlDrawer() {
			visible = false;

			_backdrop = new Sprite();
			_backdrop.graphics.beginFill(0x04070D, 0.72);
			_backdrop.graphics.drawRect(0, 0, Theme.LOGICAL_WIDTH, Theme.LOGICAL_HEIGHT);
			_backdrop.graphics.endFill();
			_backdrop.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				close();
			});
			addChild(_backdrop);

			_panel = new Sprite();
			_panel.x = Theme.SAFE_MARGIN_X;
			_panel.y = 12;
			addChild(_panel);

			Theme.drawRoundedCard(_panel.graphics, 0, 0, PANEL_W, PANEL_H, 18, Theme.BG_SURFACE, 0.98, Theme.BORDER_SUBTLE, 0.95, 1.4);

			// Header
			var crest:Sprite = Theme.createEmblem(24);
			crest.x = 16;
			crest.y = 14;
			_panel.addChild(crest);

			var header:TextField = Theme.createText("ARTIX CONTROL CENTER", 14, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 240);
			header.x = 48;
			header.y = 17;
			_panel.addChild(header);

			var closeBtn:Sprite = Theme.createPillButton("Close", 66, 26, Theme.BG_ELEVATED, Theme.TEXT_SECONDARY, 11, Theme.BORDER_SUBTLE, 0.9);
			closeBtn.x = PANEL_W - 80;
			closeBtn.y = 13;
			closeBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				close();
			});
			_panel.addChild(closeBtn);

			_tabContainer = new Sprite();
			_tabContainer.x = 14;
			_tabContainer.y = 50;
			_panel.addChild(_tabContainer);

			_contentContainer = new Sprite();
			_contentContainer.x = 16;
			_contentContainer.y = 92;
			_panel.addChild(_contentContainer);
		}

		public function open(inGame:Boolean, activeGame:GameEntry):void {
			_inGame = inGame;
			_activeGameName = activeGame != null ? activeGame.name : "Launcher Hub";
			visible = true;
			renderTabs();
			renderActiveTab();
		}

		public function close():void {
			visible = false;
		}

		private function renderTabs():void {
			while (_tabContainer.numChildren > 0) {
				_tabContainer.removeChildAt(0);
			}

			var tabs:Array = [
				{ id: "launcher", label: "Launcher" },
				{ id: "controls", label: "Controls" },
				{ id: "display",  label: "Display" },
				{ id: "diag",     label: "Debug" }
			];

			var btnW:Number = 96;
			var gap:Number = 6;
			for (var i:int = 0; i < tabs.length; i++) {
				var t:Object = tabs[i];
				var isSel:Boolean = (t.id == _activeTab);
				var btn:Sprite = Theme.createPillButton(
					t.label,
					btnW,
					28,
					isSel ? Theme.ACCENT_CRIMSON : Theme.BG_CARD,
					isSel ? 0xFFFFFF : Theme.TEXT_SECONDARY,
					11,
					isSel ? Theme.ACCENT_GOLD : Theme.BORDER_SUBTLE,
					0.85
				);
				btn.x = i * (btnW + gap);
				bindTabClick(btn, t.id);
				_tabContainer.addChild(btn);
			}
		}

		private function bindTabClick(btn:Sprite, tabId:String):void {
			btn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				_activeTab = tabId;
				renderTabs();
				renderActiveTab();
			});
		}

		private function renderActiveTab():void {
			while (_contentContainer.numChildren > 0) {
				_contentContainer.removeChildAt(0);
			}

			switch (_activeTab) {
				case "launcher":
					buildLauncherTab();
					break;
				case "controls":
					buildControlsTab();
					break;
				case "display":
					buildDisplayTab();
					break;
				case "diag":
					buildDiagTab();
					break;
			}
		}

		private function buildLauncherTab():void {
			var y:Number = 0;
			var cardW:Number = PANEL_W - 32;

			var statusCard:Sprite = new Sprite();
			Theme.drawRoundedCard(statusCard.graphics, 0, 0, cardW, 56, 12, Theme.BG_CARD, 1.0, Theme.BORDER_SUBTLE, 0.85, 1);
			var s1:TextField = Theme.createText("CURRENT SESSION", 9, Theme.ACCENT_GOLD, true, TextFormatAlign.LEFT, cardW - 24);
			s1.x = 12; s1.y = 10;
			statusCard.addChild(s1);
			var s2:TextField = Theme.createText(_activeGameName, 15, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, cardW - 24);
			s2.x = 12; s2.y = 26;
			statusCard.addChild(s2);
			_contentContainer.addChild(statusCard);
			y += 70;

			if (_inGame) {
				y = addActionRow(y, "Return to Launcher Hub", "Unload game & switch Artix titles", "Hub", Theme.ACCENT_CRIMSON, function ():void {
					close();
					if (onReturnToHub != null) onReturnToHub();
				});
				y = addActionRow(y, "Reload Active Game", "Re-fetch official client cleanly", "Reload", Theme.BG_ELEVATED, function ():void {
					close();
					if (onReloadGame != null) onReloadGame();
				});
			}

			y = addActionRow(y, "Clear Launcher Cache", "Free temporary files on device", "Clear", Theme.BG_ELEVATED, function ():void {
				if (onClearCache != null) onClearCache();
			});

			y = addActionRow(y, "Reset All Preferences", "Restore factory defaults & HUD layout", "Reset", Theme.BG_ELEVATED, function ():void {
				SettingsStore.clearAll();
				if (onResetLayout != null) onResetLayout();
				if (onSettingsChanged != null) onSettingsChanged();
				renderActiveTab();
			});

			var tip:TextField = Theme.createText(
				"Artix Mobile Launcher v" + GameCatalog.APP_VERSION + " runs directly on your iPhone/iPad via HARMAN AIR AVM2 — no external proxy or PC server required.",
				10,
				Theme.TEXT_DIM,
				false,
				TextFormatAlign.LEFT,
				cardW,
				true
			);
			tip.y = y + 12;
			_contentContainer.addChild(tip);
		}

		private function buildControlsTab():void {
			var y:Number = 0;

			y = addToggleRow(y, "Virtual 360° Joystick", "Left-thumb smooth analog movement", SettingsStore.KEY_SHOW_JOYSTICK, true);
			y = addToggleRow(y, "Joystick Slow Walk", "Gently push stick to walk slowly", SettingsStore.KEY_SLOW_WALK, false);
			y = addToggleRow(y, "Joystick Edge Dash", "Push stick past 85% to sprint/dash", SettingsStore.KEY_JOYSTICK_DASH, false);
			y = addToggleRow(y, "Mobile Skill Pads (1-6)", "Right-thumb multi-touch skill arc", SettingsStore.KEY_SHOW_SKILL_PADS, true);
			y = addCycleRow(
				y,
				"Skill Pad Style",
				"Switch between Classic squares & Infinity rings",
				SettingsStore.KEY_SKILL_STYLE,
				["Classic", "Infinity"],
				[SettingsStore.SKILL_STYLE_CLASSIC, SettingsStore.SKILL_STYLE_INFINITY],
				SettingsStore.SKILL_STYLE_INFINITY
			);
			y = addToggleRow(y, "Quick Shortcut Bar", "TAB, REST, INV, QUEST, MAP & CHAT pills", SettingsStore.KEY_SHOW_SHORTCUTS, true);
			y = addToggleRow(y, "Snap Layout to Grid", "Align dragged controls cleanly", SettingsStore.KEY_SNAP_TO_GRID, true);

			y += 6;
			var editBtn:Sprite = Theme.createPillButton("Edit HUD Layout", 190, 34, Theme.ACCENT_CRIMSON, 0xFFFFFF, 12, Theme.ACCENT_GOLD, 0.85);
			editBtn.x = 0;
			editBtn.y = y;
			editBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				close();
				if (onStartEditLayout != null) onStartEditLayout();
			});
			_contentContainer.addChild(editBtn);

			var resetBtn:Sprite = Theme.createPillButton("Reset Layout", 190, 34, Theme.BG_ELEVATED, Theme.TEXT_PRIMARY, 12, Theme.BORDER_SUBTLE, 0.9);
			resetBtn.x = 204;
			resetBtn.y = y;
			resetBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onResetLayout != null) onResetLayout();
			});
			_contentContainer.addChild(resetBtn);
		}

		private function buildDisplayTab():void {
			var y:Number = 0;

			y = addCycleRow(y, "Target Frame Rate", "Higher FPS feels smoother; 30 saves battery", SettingsStore.KEY_FPS, ["24", "30", "60"], [24, 30, 60], 30);
			y = addCycleRow(y, "Render Quality", "Lower quality boosts FPS in boss fights", SettingsStore.KEY_QUALITY, ["Low", "Med", "High"], [0, 1, 2], 1);
			y = addCycleRow(y, "Viewport Scaling", "Fit keeps 100% visible; Fill crops gutters", SettingsStore.KEY_SCALE_MODE, ["Fit", "Fill"], [SettingsStore.SCALE_FIT, SettingsStore.SCALE_FILL], SettingsStore.SCALE_FIT);
			y = addCycleRow(y, "HUD Opacity", "Transparency of touch controls", SettingsStore.KEY_HUD_OPACITY, ["45%", "70%", "85%", "100%"], [0.45, 0.70, 0.85, 1.0], 0.85, true);
			y = addToggleRow(y, "Hide Other Players (AQW)", "Massive FPS boost in Yulgar & Ultra rooms", SettingsStore.KEY_HIDE_PLAYERS, false, function (val:Boolean):void {
				if (onToggleHidePlayers != null) onToggleHidePlayers(val);
			});
			y = addToggleRow(y, "Show FPS Counter", "Display live FPS inside Artix pill", SettingsStore.KEY_SHOW_FPS_PILL, true);
			y = addToggleRow(y, "Keep Screen Awake", "Prevent iPhone auto-lock while playing", SettingsStore.KEY_KEEP_AWAKE, true);
		}

		private function buildDiagTab():void {
			var cardW:Number = PANEL_W - 32;
			var memMB:Number = Math.round((System.totalMemory / (1024 * 1024)) * 10) / 10;

			var sysInfo:TextField = Theme.createText(
				"OS: " + Capabilities.os + "  |  Runtime: " + Capabilities.version + "\n" +
				"Screen: " + Capabilities.screenResolutionX + "×" + Capabilities.screenResolutionY + " @ " + Capabilities.screenDPI + " DPI  |  RAM: " + memMB + " MB",
				10,
				Theme.ACCENT_CYAN,
				true,
				TextFormatAlign.LEFT,
				cardW,
				true
			);
			sysInfo.y = 0;
			_contentContainer.addChild(sysInfo);

			var logBox:Sprite = new Sprite();
			Theme.drawRoundedCard(logBox.graphics, 0, 0, cardW, 310, 10, Theme.BG_DEEP, 1.0, Theme.BORDER_SUBTLE, 0.9, 1);
			logBox.y = 40;

			var lines:Vector.<String> = Logger.getLines();
			var start:int = Math.max(0, lines.length - 20);
			var dump:String = "";
			for (var i:int = start; i < lines.length; i++) {
				dump += lines[i] + "\n";
			}
			if (dump == "") {
				dump = "No log entries yet.";
			}

			var logText:TextField = Theme.createText(dump, 9, Theme.TEXT_SECONDARY, false, TextFormatAlign.LEFT, cardW - 16, true);
			logText.x = 8;
			logText.y = 8;
			logText.height = 294;
			logBox.addChild(logText);
			_contentContainer.addChild(logBox);

			var clearBtn:Sprite = Theme.createPillButton("Clear Log", 110, 28, Theme.BG_ELEVATED, Theme.TEXT_SECONDARY, 11, Theme.BORDER_SUBTLE, 0.9);
			clearBtn.x = cardW - 110;
			clearBtn.y = 362;
			clearBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				Logger.clearLogFile();
				renderActiveTab();
			});
			_contentContainer.addChild(clearBtn);
		}

		private function addActionRow(y:Number, title:String, subtitle:String, btnLabel:String, btnColor:uint, handler:Function):Number {
			var cardW:Number = PANEL_W - 32;
			var row:Sprite = new Sprite();
			row.y = y;
			Theme.drawRoundedCard(row.graphics, 0, 0, cardW, 48, 10, Theme.BG_CARD, 0.92, Theme.BORDER_SUBTLE, 0.65, 1);

			var t1:TextField = Theme.createText(title, 12, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, cardW - 108);
			t1.x = 12; t1.y = 8;
			row.addChild(t1);

			var t2:TextField = Theme.createText(subtitle, 10, Theme.TEXT_DIM, false, TextFormatAlign.LEFT, cardW - 108);
			t2.x = 12; t2.y = 26;
			row.addChild(t2);

			var btn:Sprite = Theme.createPillButton(btnLabel, 78, 28, btnColor, 0xFFFFFF, 11, Theme.BORDER_SUBTLE, 0.7);
			btn.x = cardW - 88;
			btn.y = 10;
			btn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				handler();
			});
			row.addChild(btn);

			_contentContainer.addChild(row);
			return y + 56;
		}

		private function addToggleRow(y:Number, title:String, subtitle:String, key:String, defaultVal:Boolean, extraCallback:Function = null):Number {
			var cardW:Number = PANEL_W - 32;
			var current:Boolean = SettingsStore.getBool(key, defaultVal);

			var row:Sprite = new Sprite();
			row.y = y;
			row.buttonMode = true;
			Theme.drawRoundedCard(row.graphics, 0, 0, cardW, 44, 10, Theme.BG_CARD, 0.92, Theme.BORDER_SUBTLE, 0.6, 1);

			var t1:TextField = Theme.createText(title, 12, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, cardW - 86);
			t1.x = 12; t1.y = 6;
			row.addChild(t1);

			var t2:TextField = Theme.createText(subtitle, 9, Theme.TEXT_DIM, false, TextFormatAlign.LEFT, cardW - 86);
			t2.x = 12; t2.y = 24;
			row.addChild(t2);

			var pill:Sprite = Theme.createPillButton(
				current ? "ON" : "OFF",
				56,
				24,
				current ? Theme.ACCENT_EMERALD : Theme.BG_DEEP,
				current ? 0x09130D : Theme.TEXT_DIM,
				10,
				current ? Theme.ACCENT_EMERALD : Theme.BORDER_SUBTLE,
				0.9
			);
			pill.x = cardW - 66;
			pill.y = 10;
			row.addChild(pill);

			row.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				var next:Boolean = !SettingsStore.getBool(key, defaultVal);
				SettingsStore.setBool(key, next);
				if (extraCallback != null) extraCallback(next);
				if (onSettingsChanged != null) onSettingsChanged();
				renderActiveTab();
			});

			_contentContainer.addChild(row);
			return y + 50;
		}

		private function addCycleRow(
			y:Number,
			title:String,
			subtitle:String,
			key:String,
			labels:Array,
			values:Array,
			defaultVal:Number,
			isNumber:Boolean = false
		):Number {
			var cardW:Number = PANEL_W - 32;
			var currentVal:Number = isNumber ? SettingsStore.getNumber(key, defaultVal) : SettingsStore.getInt(key, int(defaultVal));
			var idx:int = 0;
			for (var i:int = 0; i < values.length; i++) {
				if (Math.abs(Number(values[i]) - currentVal) < 0.01) {
					idx = i;
					break;
				}
			}

			var row:Sprite = new Sprite();
			row.y = y;
			row.buttonMode = true;
			Theme.drawRoundedCard(row.graphics, 0, 0, cardW, 44, 10, Theme.BG_CARD, 0.92, Theme.BORDER_SUBTLE, 0.6, 1);

			var t1:TextField = Theme.createText(title, 12, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, cardW - 104);
			t1.x = 12; t1.y = 6;
			row.addChild(t1);

			var t2:TextField = Theme.createText(subtitle, 9, Theme.TEXT_DIM, false, TextFormatAlign.LEFT, cardW - 104);
			t2.x = 12; t2.y = 24;
			row.addChild(t2);

			var pill:Sprite = Theme.createPillButton(String(labels[idx]), 78, 24, Theme.BG_ELEVATED, Theme.ACCENT_GOLD, 10, Theme.ACCENT_GOLD, 0.7);
			pill.x = cardW - 88;
			pill.y = 10;
			row.addChild(pill);

			row.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				var nextIdx:int = (idx + 1) % values.length;
				if (isNumber) {
					SettingsStore.setNumber(key, Number(values[nextIdx]));
				} else {
					SettingsStore.setInt(key, int(values[nextIdx]));
				}
				if (onSettingsChanged != null) onSettingsChanged();
				renderActiveTab();
			});

			_contentContainer.addChild(row);
			return y + 50;
		}

	}

}
