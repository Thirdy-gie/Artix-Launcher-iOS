package ui {

	import config.GameCatalog;
	import config.GameEntry;

	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.events.MouseEvent;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;

	/**
	 * Native full-screen Artix Game Launcher Hub designed for iPhone & iPad landscape.
	 * Zero external HTML/URL dependency for the launcher shell itself.
	 */
	public class LauncherHub extends Sprite {

		public var onLaunchGame:Function;   // function(entry:GameEntry):void
		public var onOpenSettings:Function; // function():void
		public var onClearCache:Function;   // function():void
		public var onCancelLoad:Function;   // function():void

		private var _statusPillText:TextField;
		private var _heroEventText:TextField;
		private var _heroVersionText:TextField;

		private var _loadingOverlay:Sprite;
		private var _loadingPhaseText:TextField;
		private var _loadingDetailText:TextField;
		private var _loadingBarFill:Sprite;

		private var _modalOverlay:Sprite;
		private var _modalTitle:TextField;
		private var _modalBody:TextField;

		public function LauncherHub() {
			drawBackground();
			buildTopBar();
			buildHeroAQWCard();
			buildNativeGrid();
			buildLegacyRow();
			buildLoadingOverlay();
			buildModalOverlay();
		}

		public function setAQWVersionInfo(info:Object):void {
			if (info == null) {
				return;
			}
			var ver:String = info.sVersion ? String(info.sVersion) : "LIVE";
			var title:String = info.sTitle ? String(info.sTitle) : "AdventureQuest Worlds";
			_statusPillText.text = "ONLINE · AQW " + ver;
			_heroEventText.text = title;
			_heroVersionText.text = "Official Client " + (info.sFile ? String(info.sFile) : "Latest") + " · Direct Artix Servers";
		}

		public function showLoading(phase:String, percent:Number, detail:String):void {
			_loadingOverlay.visible = true;
			_loadingPhaseText.text = phase;
			_loadingDetailText.text = detail;

			var clamped:Number = Math.max(0.03, Math.min(1.0, percent));
			var g:Graphics = _loadingBarFill.graphics;
			g.clear();
			Theme.drawRoundedCard(g, 0, 0, Math.round(380 * clamped), 12, 6, Theme.ACCENT_CRIMSON, 1.0, Theme.ACCENT_GOLD, 0.75, 1);
		}

		public function hideLoading():void {
			_loadingOverlay.visible = false;
		}

		public function showModal(title:String, body:String):void {
			hideLoading();
			_modalTitle.text = title;
			_modalBody.text = body;
			_modalOverlay.visible = true;
		}

		public function hideModal():void {
			_modalOverlay.visible = false;
		}

		private function drawBackground():void {
			var g:Graphics = graphics;
			g.beginFill(Theme.BG_DEEP, 1.0);
			g.drawRect(0, 0, Theme.LOGICAL_WIDTH, Theme.LOGICAL_HEIGHT);
			g.endFill();

			// Ambient crimson top-left atmospheric glow
			g.beginFill(Theme.ACCENT_CRIMSON, 0.10);
			g.drawCircle(180, 90, 260);
			g.endFill();

			// Ambient gold bottom-right glow
			g.beginFill(Theme.ACCENT_GOLD, 0.06);
			g.drawCircle(830, 480, 220);
			g.endFill();

			// Top bar divider
			g.lineStyle(1, Theme.BORDER_SUBTLE, 0.7);
			g.moveTo(Theme.SAFE_MARGIN_X, 62);
			g.lineTo(Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X, 62);
		}

		private function buildTopBar():void {
			var leftX:Number = Theme.SAFE_MARGIN_X;

			var crest:Sprite = Theme.createEmblem(36);
			crest.x = leftX;
			crest.y = 14;
			addChild(crest);

			var brand:TextField = Theme.createText("ARTIX LAUNCHER", 18, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 200);
			brand.x = leftX + 46;
			brand.y = 14;
			addChild(brand);

			var sub:TextField = Theme.createText("iOS NATIVE EDITION · v" + GameCatalog.APP_VERSION, 10, Theme.ACCENT_GOLD, true, TextFormatAlign.LEFT, 220);
			sub.x = leftX + 46;
			sub.y = 37;
			addChild(sub);

			// Live Server Status Pill
			var statusPill:Sprite = new Sprite();
			Theme.drawRoundedCard(statusPill.graphics, 0, 0, 195, 28, 14, Theme.BG_CARD, 0.95, Theme.ACCENT_EMERALD, 0.6, 1);
			statusPill.graphics.lineStyle(0, 0, 0);
			statusPill.graphics.beginFill(Theme.ACCENT_EMERALD, 1.0);
			statusPill.graphics.drawCircle(14, 14, 4);
			statusPill.graphics.endFill();
			statusPill.x = 468;
			statusPill.y = 18;

			_statusPillText = Theme.createText("CHECKING SERVERS...", 10, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 165);
			_statusPillText.x = 24;
			_statusPillText.y = 7;
			statusPill.addChild(_statusPillText);
			addChild(statusPill);

			var rightEdge:Number = Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X;

			var settingsBtn:Sprite = Theme.createPillButton("Settings", 86, 30, Theme.BG_CARD, Theme.TEXT_PRIMARY, 11, Theme.BORDER_SUBTLE, 0.9);
			settingsBtn.x = rightEdge - 86;
			settingsBtn.y = 17;
			settingsBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onOpenSettings != null) onOpenSettings();
			});
			addChild(settingsBtn);

			var cacheBtn:Sprite = Theme.createPillButton("Clear Cache", 94, 30, Theme.BG_CARD, Theme.TEXT_SECONDARY, 11, Theme.BORDER_SUBTLE, 0.9);
			cacheBtn.x = rightEdge - 86 - 10 - 94;
			cacheBtn.y = 17;
			cacheBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onClearCache != null) onClearCache();
			});
			addChild(cacheBtn);
		}

		private function buildHeroAQWCard():void {
			var aqw:GameEntry = GameCatalog.getById("aqw");
			var ptr:GameEntry = GameCatalog.getById("aqwtest");

			var cardX:Number = Theme.SAFE_MARGIN_X;
			var cardY:Number = 76;
			var cardW:Number = Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X * 2;
			var cardH:Number = 152;

			var hero:Sprite = new Sprite();
			hero.x = cardX;
			hero.y = cardY;
			Theme.drawRoundedCard(hero.graphics, 0, 0, cardW, cardH, 16, Theme.BG_CARD, 0.98, Theme.ACCENT_CRIMSON, 0.75, 1.5);

			// Left crimson accent bar
			hero.graphics.lineStyle(0, 0, 0);
			hero.graphics.beginFill(Theme.ACCENT_CRIMSON, 1.0);
			hero.graphics.drawRoundRect(0, 0, 8, cardH, 8, 8);
			hero.graphics.endFill();

			// Decorative right-side dragon crest watermark
			var wm:Sprite = Theme.createEmblem(122, Theme.ACCENT_CRIMSON_DARK, Theme.ACCENT_GOLD);
			wm.x = cardW - 148;
			wm.y = 15;
			wm.alpha = 0.22;
			hero.addChild(wm);

			// Featured pill
			var pill:Sprite = new Sprite();
			Theme.drawRoundedCard(pill.graphics, 0, 0, 142, 22, 11, Theme.ACCENT_CRIMSON, 0.24, Theme.ACCENT_CRIMSON, 0.85, 1);
			pill.x = 24;
			pill.y = 16;
			var pillTxt:TextField = Theme.createText("FEATURED · NATIVE AS3", 9, Theme.ACCENT_GOLD, true, TextFormatAlign.CENTER, 142);
			pillTxt.y = 4;
			pill.addChild(pillTxt);
			hero.addChild(pill);

			var title:TextField = Theme.createText("AdventureQuest Worlds", 24, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, 460);
			title.x = 24;
			title.y = 42;
			hero.addChild(title);

			_heroEventText = Theme.createText("Real-Time Fantasy MMORPG — Official Live Client", 13, Theme.ACCENT_GOLD, true, TextFormatAlign.LEFT, 520);
			_heroEventText.x = 24;
			_heroEventText.y = 74;
			hero.addChild(_heroEventText);

			_heroVersionText = Theme.createText("Native AVM2 Runtime · 360° Joystick · Custom Skill Pads · Direct TCP", 11, Theme.TEXT_SECONDARY, false, TextFormatAlign.LEFT, 540);
			_heroVersionText.x = 24;
			_heroVersionText.y = 95;
			hero.addChild(_heroVersionText);

			// Primary Play CTA
			var playBtn:Sprite = Theme.createPillButton("PLAY AQW", 156, 38, Theme.ACCENT_CRIMSON, 0xFFFFFF, 14, Theme.ACCENT_GOLD, 0.9);
			playBtn.x = cardW - 180;
			playBtn.y = 50;
			playBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onLaunchGame != null) onLaunchGame(aqw);
			});
			hero.addChild(playBtn);

			// Secondary PTR button
			var ptrBtn:Sprite = Theme.createPillButton("Launch PTR / Test", 156, 28, Theme.BG_ELEVATED, Theme.TEXT_SECONDARY, 11, Theme.BORDER_SUBTLE, 0.85);
			ptrBtn.x = cardW - 180;
			ptrBtn.y = 98;
			ptrBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onLaunchGame != null) onLaunchGame(ptr);
			});
			hero.addChild(ptrBtn);

			// Feature micro-badges along bottom-left
			var tags:Array = ["Direct Servers", "Multi-Touch HUD", "No URL / No PC Needed"];
			var tx:Number = 24;
			for (var i:int = 0; i < tags.length; i++) {
				var tagTxt:TextField = Theme.createText("• " + tags[i], 10, Theme.TEXT_DIM, true);
				tagTxt.x = tx;
				tagTxt.y = 122;
				hero.addChild(tagTxt);
				tx += tagTxt.textWidth + 20;
			}

			addChild(hero);
		}

		private function buildNativeGrid():void {
			var sectionLabel:TextField = Theme.createText("MORE ARTIX GAMES — NATIVE ON iOS", 11, Theme.TEXT_SECONDARY, true, TextFormatAlign.LEFT, 360);
			sectionLabel.x = Theme.SAFE_MARGIN_X;
			sectionLabel.y = 242;
			addChild(sectionLabel);

			var ids:Array = ["ed", "os", "iq", "aq3d"];
			var totalW:Number = Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X * 2;
			var gap:Number = 12;
			var cardW:Number = Math.floor((totalW - gap * (ids.length - 1)) / ids.length);
			var cardH:Number = 132;
			var startY:Number = 262;

			for (var i:int = 0; i < ids.length; i++) {
				var entry:GameEntry = GameCatalog.getById(String(ids[i]));
				if (entry == null) continue;
				var card:Sprite = createGameCard(entry, cardW, cardH);
				card.x = Theme.SAFE_MARGIN_X + i * (cardW + gap);
				card.y = startY;
				addChild(card);
			}
		}

		private function buildLegacyRow():void {
			var sectionLabel:TextField = Theme.createText("CLASSIC FLASH ARCHIVE (AS2 / AVM1 — DESKTOP AIR BUILD)", 11, Theme.TEXT_DIM, true, TextFormatAlign.LEFT, 520);
			sectionLabel.x = Theme.SAFE_MARGIN_X;
			sectionLabel.y = 410;
			addChild(sectionLabel);

			var ids:Array = ["df", "aq", "mq"];
			var totalW:Number = Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X * 2;
			var gap:Number = 12;
			var cardW:Number = Math.floor((totalW - gap * (ids.length - 1)) / ids.length);
			var cardH:Number = 96;
			var startY:Number = 430;

			for (var i:int = 0; i < ids.length; i++) {
				var entry:GameEntry = GameCatalog.getById(String(ids[i]));
				if (entry == null) continue;
				var card:Sprite = createCompactLegacyCard(entry, cardW, cardH);
				card.x = Theme.SAFE_MARGIN_X + i * (cardW + gap);
				card.y = startY;
				addChild(card);
			}
		}

		private function createGameCard(entry:GameEntry, w:Number, h:Number):Sprite {
			var card:Sprite = new Sprite();
			card.buttonMode = true;
			Theme.drawRoundedCard(card.graphics, 0, 0, w, h, 14, Theme.BG_CARD, 0.96, Theme.BORDER_SUBTLE, 0.9, 1);

			// Top accent strip
			card.graphics.lineStyle(0, 0, 0);
			card.graphics.beginFill(entry.accentColor, 0.95);
			card.graphics.drawRoundRect(0, 0, w, 5, 5, 5);
			card.graphics.endFill();

			// Badge
			var badge:Sprite = new Sprite();
			Theme.drawRoundedCard(badge.graphics, 0, 0, 82, 20, 10, entry.accentColor, 0.22, entry.accentColor, 0.75, 1);
			badge.x = 12;
			badge.y = 14;
			var badgeTxt:TextField = Theme.createText(entry.badge, 9, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, 82);
			badgeTxt.y = 3;
			badge.addChild(badgeTxt);
			card.addChild(badge);

			var title:TextField = Theme.createText(entry.name, 14, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, w - 24);
			title.x = 12;
			title.y = 40;
			card.addChild(title);

			var sub:TextField = Theme.createText(entry.subtitle, 10, Theme.TEXT_SECONDARY, false, TextFormatAlign.LEFT, w - 24);
			sub.x = 12;
			sub.y = 60;
			card.addChild(sub);

			var actionLabel:String = entry.engine == GameEntry.ENGINE_IOS_APP ? "OPEN APP" : "LAUNCH";
			var btn:Sprite = Theme.createPillButton(actionLabel, w - 24, 28, Theme.BG_ELEVATED, Theme.TEXT_PRIMARY, 11, entry.accentColor, 0.8);
			btn.x = 12;
			btn.y = h - 38;
			card.addChild(btn);

			card.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onLaunchGame != null) onLaunchGame(entry);
			});

			return card;
		}

		private function createCompactLegacyCard(entry:GameEntry, w:Number, h:Number):Sprite {
			var card:Sprite = new Sprite();
			card.buttonMode = true;
			Theme.drawRoundedCard(card.graphics, 0, 0, w, h, 12, Theme.BG_SURFACE, 0.92, Theme.BORDER_SUBTLE, 0.65, 1);

			card.graphics.lineStyle(0, 0, 0);
			card.graphics.beginFill(entry.accentColor, 0.65);
			card.graphics.drawRoundRect(0, 0, 5, h, 5, 5);
			card.graphics.endFill();

			var title:TextField = Theme.createText(entry.name, 14, Theme.TEXT_PRIMARY, true, TextFormatAlign.LEFT, w - 104);
			title.x = 14;
			title.y = 14;
			card.addChild(title);

			var pill:Sprite = new Sprite();
			Theme.drawRoundedCard(pill.graphics, 0, 0, 78, 18, 9, Theme.BG_ELEVATED, 1.0, Theme.BORDER_SUBTLE, 0.8, 1);
			pill.x = w - 90;
			pill.y = 14;
			var pillTxt:TextField = Theme.createText(entry.badge, 8, Theme.TEXT_SECONDARY, true, TextFormatAlign.CENTER, 78);
			pillTxt.y = 3;
			pill.addChild(pillTxt);
			card.addChild(pill);

			var desc:TextField = Theme.createText(entry.subtitle + " · Tap for compatibility details", 10, Theme.TEXT_DIM, false, TextFormatAlign.LEFT, w - 26, true);
			desc.x = 14;
			desc.y = 40;
			card.addChild(desc);

			card.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onLaunchGame != null) onLaunchGame(entry);
			});

			return card;
		}

		private function buildLoadingOverlay():void {
			_loadingOverlay = new Sprite();
			_loadingOverlay.visible = false;

			var g:Graphics = _loadingOverlay.graphics;
			g.beginFill(0x05080F, 0.86);
			g.drawRect(0, 0, Theme.LOGICAL_WIDTH, Theme.LOGICAL_HEIGHT);
			g.endFill();

			var panelW:Number = 440;
			var panelH:Number = 196;
			var px:Number = Math.round((Theme.LOGICAL_WIDTH - panelW) * 0.5);
			var py:Number = Math.round((Theme.LOGICAL_HEIGHT - panelH) * 0.5);

			Theme.drawRoundedCard(g, px, py, panelW, panelH, 18, Theme.BG_CARD, 0.98, Theme.ACCENT_GOLD, 0.75, 1.5);

			var crest:Sprite = Theme.createEmblem(34);
			crest.x = px + Math.round((panelW - 34) * 0.5);
			crest.y = py + 18;
			_loadingOverlay.addChild(crest);

			_loadingPhaseText = Theme.createText("Connecting to Artix Servers...", 16, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, panelW - 32);
			_loadingPhaseText.x = px + 16;
			_loadingPhaseText.y = py + 62;
			_loadingOverlay.addChild(_loadingPhaseText);

			_loadingDetailText = Theme.createText("Preparing official game client", 11, Theme.TEXT_SECONDARY, false, TextFormatAlign.CENTER, panelW - 32);
			_loadingDetailText.x = px + 16;
			_loadingDetailText.y = py + 88;
			_loadingOverlay.addChild(_loadingDetailText);

			// Progress bar track
			var barTrack:Sprite = new Sprite();
			Theme.drawRoundedCard(barTrack.graphics, 0, 0, 380, 12, 6, Theme.BG_DEEP, 1.0, Theme.BORDER_SUBTLE, 0.9, 1);
			barTrack.x = px + 30;
			barTrack.y = py + 118;
			_loadingOverlay.addChild(barTrack);

			_loadingBarFill = new Sprite();
			_loadingBarFill.x = px + 30;
			_loadingBarFill.y = py + 118;
			_loadingOverlay.addChild(_loadingBarFill);

			var cancelBtn:Sprite = Theme.createPillButton("Cancel", 110, 30, Theme.BG_ELEVATED, Theme.TEXT_SECONDARY, 12, Theme.BORDER_SUBTLE, 0.9);
			cancelBtn.x = px + Math.round((panelW - 110) * 0.5);
			cancelBtn.y = py + 148;
			cancelBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				hideLoading();
				if (onCancelLoad != null) onCancelLoad();
			});
			_loadingOverlay.addChild(cancelBtn);

			addChild(_loadingOverlay);
		}

		private function buildModalOverlay():void {
			_modalOverlay = new Sprite();
			_modalOverlay.visible = false;

			var g:Graphics = _modalOverlay.graphics;
			g.beginFill(0x05080F, 0.84);
			g.drawRect(0, 0, Theme.LOGICAL_WIDTH, Theme.LOGICAL_HEIGHT);
			g.endFill();

			var w:Number = 480;
			var h:Number = 220;
			var px:Number = Math.round((Theme.LOGICAL_WIDTH - w) * 0.5);
			var py:Number = Math.round((Theme.LOGICAL_HEIGHT - h) * 0.5);

			Theme.drawRoundedCard(g, px, py, w, h, 18, Theme.BG_CARD, 0.98, Theme.ACCENT_CRIMSON, 0.8, 1.5);

			_modalTitle = Theme.createText("Notice", 17, Theme.ACCENT_GOLD, true, TextFormatAlign.LEFT, w - 44);
			_modalTitle.x = px + 22;
			_modalTitle.y = py + 22;
			_modalOverlay.addChild(_modalTitle);

			_modalBody = Theme.createText("", 12, Theme.TEXT_PRIMARY, false, TextFormatAlign.LEFT, w - 44, true);
			_modalBody.x = px + 22;
			_modalBody.y = py + 56;
			_modalBody.height = 104;
			_modalOverlay.addChild(_modalBody);

			var okBtn:Sprite = Theme.createPillButton("Got It", 120, 34, Theme.ACCENT_CRIMSON, 0xFFFFFF, 13, Theme.ACCENT_GOLD, 0.8);
			okBtn.x = px + w - 142;
			okBtn.y = py + h - 50;
			okBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				hideModal();
			});
			_modalOverlay.addChild(okBtn);

			addChild(_modalOverlay);
		}

	}

}
