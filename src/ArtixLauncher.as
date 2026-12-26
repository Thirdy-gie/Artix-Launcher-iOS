package {

	import config.GameCatalog;
	import config.GameEntry;
	import config.SettingsStore;

	import flash.desktop.NativeApplication;
	import flash.desktop.SystemIdleMode;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	import flash.display.StageDisplayState;
	import flash.display.StageQuality;
	import flash.display.StageScaleMode;
	import flash.events.Event;
	import flash.events.UncaughtErrorEvent;
	import flash.ui.Multitouch;
	import flash.ui.MultitouchInputMode;

	import runtime.AQWBridge;
	import runtime.GameHost;

	import ui.ControlDrawer;
	import ui.LauncherHub;
	import ui.Theme;
	import ui.ToastOverlay;
	import ui.TouchHUD;
	import ui.WebViewBar;

	import util.Logger;

	[SWF(width="960", height="550", frameRate="30", backgroundColor="#090C12")]
	public class ArtixLauncher extends Sprite {

		private var _host:GameHost;
		private var _aqwBridge:AQWBridge;

		private var _hub:LauncherHub;
		private var _hud:TouchHUD;
		private var _drawer:ControlDrawer;
		private var _webViewBar:WebViewBar;
		private var _toast:ToastOverlay;

		public function ArtixLauncher() {
			if (stage != null) {
				initialize();
			} else {
				addEventListener(Event.ADDED_TO_STAGE, initialize, false, 0, true);
			}
		}

		private function initialize(event:Event = null):void {
			removeEventListener(Event.ADDED_TO_STAGE, initialize);

			Logger.log("BOOT", GameCatalog.APP_NAME + " v" + GameCatalog.APP_VERSION + " starting...");

			loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtError);

			try {
				Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
			} catch (err:Error) {
				Logger.warn("BOOT", "Multitouch setup note: " + err.message);
			}

			stage.color = Theme.BG_DEEP;
			stage.addEventListener(Event.RESIZE, syncStageViewport, false, 0, true);
			NativeApplication.nativeApplication.addEventListener(Event.ACTIVATE, syncStageViewport, false, 0, true);

			_host = new GameHost(stage);
			_aqwBridge = new AQWBridge(stage);

			buildUI();
			wireCallbacks();
			applyDisplaySettings();
			syncStageViewport();

			_host.fetchAQWStatus();
		}

		private function buildUI():void {
			_hub = new LauncherHub();
			addChild(_hub);

			_hud = new TouchHUD(_aqwBridge);
			_hud.visible = false;
			addChild(_hud);

			_webViewBar = new WebViewBar();
			addChild(_webViewBar);

			_drawer = new ControlDrawer();
			addChild(_drawer);

			_toast = new ToastOverlay();
			addChild(_toast);
		}

		private function wireCallbacks():void {
			var self:ArtixLauncher = this;

			_host.onVersionInfo = function (info:Object):void {
				_hub.setAQWVersionInfo(info);
			};

			_host.onProgress = function (phase:String, percent:Number, detail:String):void {
				_hub.showLoading(phase, percent, detail);
			};

			_host.onGameReady = function (entry:GameEntry, content:DisplayObject, isWebView:Boolean):void {
				_hub.hideLoading();
				_hub.visible = false;

				if (isWebView) {
					_hud.visible = false;
					_webViewBar.showFor(entry.name);
					syncStageViewport();
				} else {
					_webViewBar.hide();
					if (entry.engine == GameEntry.ENGINE_AQW_LIVE) {
						_aqwBridge.attach(content as MovieClip);
					} else {
						_aqwBridge.detach();
					}
					_hud.setGameMode(entry.supportsTouchHUD);
					_hud.visible = true;
					// Ensure overlay shell stays above the game attached at stage[0]
					if (stage != null && self.parent == stage) {
						stage.setChildIndex(self, stage.numChildren - 1);
					}
					syncStageViewport();
					_toast.show(entry.name + " ready — tap ARTIX pill for controls", Theme.ACCENT_GOLD);
				}
			};

			_host.onError = function (title:String, detail:String):void {
				_hub.showModal(title, detail);
			};

			_hub.onLaunchGame = function (entry:GameEntry):void {
				_host.launch(entry);
			};

			_hub.onOpenSettings = function ():void {
				_drawer.open(false, null);
			};

			_hub.onClearCache = function ():void {
				var count:int = _host.clearCache();
				_toast.show("Cache cleared (" + count + " items removed)", Theme.ACCENT_EMERALD);
			};

			_hub.onCancelLoad = function ():void {
				_host.cancelLoad();
			};

			_hud.onOpenDrawer = function ():void {
				_drawer.open(_host.isRunning, _host.activeGame);
			};

			_hud.onLayoutDone = function ():void {
				_toast.show("HUD layout saved", Theme.ACCENT_EMERALD);
			};

			_webViewBar.onBackToHub = returnToLauncherHub;
			_webViewBar.onReload = function ():void {
				_host.reloadWebView();
			};

			_drawer.onReturnToHub = returnToLauncherHub;
			_drawer.onReloadGame = function ():void {
				var current:GameEntry = _host.activeGame;
				if (current != null) {
					returnToLauncherHub();
					_host.launch(current);
				}
			};
			_drawer.onClearCache = function ():void {
				var count:int = _host.clearCache();
				_toast.show("Cache cleared (" + count + " items removed)", Theme.ACCENT_EMERALD);
			};
			_drawer.onSettingsChanged = function ():void {
				applyDisplaySettings();
				_hud.applyPreferences();
				syncStageViewport();
			};
			_drawer.onStartEditLayout = function ():void {
				if (!_host.isRunning || _host.isWebViewActive) {
					_toast.show("Launch a game first to edit its Touch HUD", Theme.ACCENT_GOLD);
					return;
				}
				_hud.setEditMode(true);
			};
			_drawer.onResetLayout = function ():void {
				_hud.resetLayouts();
				_toast.show("HUD layout restored to defaults", Theme.ACCENT_GOLD);
			};
			_drawer.onToggleHidePlayers = function (hide:Boolean):void {
				_aqwBridge.setHideOtherPlayers(hide);
				_toast.show(hide ? "Other players hidden (FPS Boost ON)" : "Other players visible", Theme.ACCENT_CYAN);
			};
		}

		private function returnToLauncherHub():void {
			_aqwBridge.detach();
			_host.unloadCurrent();
			_hud.setEditMode(false);
			_hud.visible = false;
			_webViewBar.hide();
			_hub.visible = true;
			syncStageViewport();
			_toast.show("Returned to Artix Launcher Hub", Theme.ACCENT_GOLD, 1800);
		}

		private function applyDisplaySettings():void {
			var fps:int = SettingsStore.getInt(SettingsStore.KEY_FPS, 30);
			stage.frameRate = fps;

			var qualityIdx:int = SettingsStore.getInt(SettingsStore.KEY_QUALITY, 1);
			if (qualityIdx == 0) {
				stage.quality = StageQuality.LOW;
			} else if (qualityIdx == 2) {
				stage.quality = StageQuality.HIGH;
			} else {
				stage.quality = StageQuality.MEDIUM;
			}

			var keepAwake:Boolean = SettingsStore.getBool(SettingsStore.KEY_KEEP_AWAKE, true);
			try {
				NativeApplication.nativeApplication.systemIdleMode = keepAwake
					? SystemIdleMode.KEEP_AWAKE
					: SystemIdleMode.NORMAL;
			} catch (err:Error) {
				// Ignore on desktop runtimes that do not implement idle mode.
			}
		}

		private function syncStageViewport(event:Event = null):void {
			stage.align = "";
			var scalePref:int = SettingsStore.getInt(SettingsStore.KEY_SCALE_MODE, SettingsStore.SCALE_FIT);
			if (_host.isRunning && !_host.isWebViewActive) {
				stage.scaleMode = (scalePref == SettingsStore.SCALE_FILL)
					? StageScaleMode.NO_BORDER
					: StageScaleMode.SHOW_ALL;
			} else {
				stage.scaleMode = StageScaleMode.SHOW_ALL;
			}

			stage.fullScreenSourceRect = null;

			try {
				if (stage.displayState == StageDisplayState.NORMAL) {
					stage.displayState = StageDisplayState.FULL_SCREEN_INTERACTIVE;
				}
			} catch (err:Error) {
				// Safe fallback when fullscreen is managed by OS window chrome.
			}

			if (_host.isWebViewActive) {
				var scaleRatio:Number = stage.stageHeight / Theme.LOGICAL_HEIGHT;
				_host.updateWebViewViewport(Math.ceil(46 * scaleRatio));
			}
		}

		private function onUncaughtError(event:UncaughtErrorEvent):void {
			event.preventDefault();
			var msg:String = event.error is Error ? Error(event.error).message : String(event.error);
			Logger.error("UNCAUGHT", msg);
		}

	}

}
