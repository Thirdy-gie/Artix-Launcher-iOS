package runtime {

	import config.GameCatalog;
	import config.GameEntry;
	import config.SettingsStore;

	import flash.display.DisplayObject;
	import flash.display.Loader;
	import flash.display.MovieClip;
	import flash.display.Stage;
	import flash.events.ErrorEvent;
	import flash.events.Event;
	import flash.events.IOErrorEvent;
	import flash.events.ProgressEvent;
	import flash.events.SecurityErrorEvent;
	import flash.events.UncaughtErrorEvent;
	import flash.filesystem.File;
	import flash.geom.Rectangle;
	import flash.media.StageWebView;
	import flash.net.URLLoader;
	import flash.net.URLLoaderDataFormat;
	import flash.net.URLRequest;
	import flash.net.URLRequestHeader;
	import flash.net.navigateToURL;
	import flash.system.ApplicationDomain;
	import flash.system.LoaderContext;
	import flash.system.System;
	import flash.utils.ByteArray;

	import util.Logger;

	/**
	 * Unified native runtime host for Artix games on iOS and Desktop AIR.
	 * Uses official live HTTPS endpoints + loadBytes(allowCodeImport=true) so
	 * AVM2/AS3 games execute natively under HARMAN AIR ipa-test-interpreter
	 * without bytecode patching, external web proxies, or jailbreak/JIT.
	 */
	public class GameHost {

		private var _stage:Stage;
		private var _activeGame:GameEntry;
		private var _activeLoader:Loader;
		private var _activeContent:DisplayObject;
		private var _webView:StageWebView;

		private var _versionLoader:URLLoader;
		private var _binaryLoader:URLLoader;
		private var _aqwVersionData:Object;
		private var _loading:Boolean = false;
		private var _cancelled:Boolean = false;

		public var onProgress:Function;   // function(phase:String, percent:Number, detail:String):void
		public var onGameReady:Function;  // function(entry:GameEntry, content:DisplayObject, isWebView:Boolean):void
		public var onError:Function;      // function(title:String, detail:String):void
		public var onVersionInfo:Function; // function(info:Object):void

		public function GameHost(stageRef:Stage) {
			_stage = stageRef;
		}

		public function get activeGame():GameEntry {
			return _activeGame;
		}

		public function get activeContent():DisplayObject {
			return _activeContent;
		}

		public function get activeMovieClip():MovieClip {
			return _activeContent as MovieClip;
		}

		public function get isWebViewActive():Boolean {
			return _webView != null;
		}

		public function get isRunning():Boolean {
			return _activeContent != null || _webView != null;
		}

		public function get isLoading():Boolean {
			return _loading;
		}

		/**
		 * Lightweight live status ping for the Launcher Hub hero banner.
		 */
		public function fetchAQWStatus():void {
			var probe:URLLoader = new URLLoader();
			probe.dataFormat = URLLoaderDataFormat.TEXT;
			probe.addEventListener(Event.COMPLETE, function (e:Event):void {
				try {
					var parsed:Object = JSON.parse(String(probe.data));
					_aqwVersionData = parsed;
					Logger.log("AQW", "Live version " + parsed.sVersion + " (" + parsed.sFile + ") - " + parsed.sTitle);
					if (onVersionInfo != null) {
						onVersionInfo(parsed);
					}
				} catch (err:Error) {
					Logger.warn("AQW", "Version JSON parse error: " + err.message);
				}
			});
			probe.addEventListener(IOErrorEvent.IO_ERROR, function (e:IOErrorEvent):void {
				Logger.warn("AQW", "Version check offline: " + e.text);
			});
			probe.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function (e:SecurityErrorEvent):void {
				Logger.warn("AQW", "Version check security error: " + e.text);
			});

			try {
				probe.load(buildLauncherRequest(GameCatalog.AQW_VERSION_API + "?ver=" + new Date().time));
			} catch (err:Error) {
				Logger.warn("AQW", "Version probe failed: " + err.message);
			}
		}

		public function launch(entry:GameEntry):void {
			if (entry == null) {
				return;
			}

			unloadCurrent();
			_activeGame = entry;
			_cancelled = false;

			SettingsStore.setString(SettingsStore.KEY_LAST_GAME, entry.id);
			Logger.log("HOST", "Launching " + entry.name + " [" + entry.engine + "]");

			if (entry.engine == GameEntry.ENGINE_IOS_APP) {
				launchNativeAppHandoff(entry);
				return;
			}

			if (entry.engine == GameEntry.ENGINE_WEBVIEW) {
				launchEmbeddedWebView(entry);
				return;
			}

			if (entry.engine == GameEntry.ENGINE_LEGACY_AS2) {
				if (onError != null) {
					onError(
						entry.name + " uses Classic Flash (AS2 / AVM1)",
						"Artix built " + entry.name + " on ActionScript 2 (AVM1). HARMAN AIR on iOS executes ActionScript 3 (AVM2) natively—which powers AQW, EpicDuel, and OverSoul.\n\nUse the Windows/macOS Desktop build of Artix Launcher or Ruffle Desktop to play " + entry.name + "."
					);
				}
				_activeGame = null;
				return;
			}

			_loading = true;
			if (entry.engine == GameEntry.ENGINE_AQW_LIVE) {
				startAQWLiveFlow(entry);
			} else {
				downloadSWFBytes(entry.url, entry);
			}
		}

		public function cancelLoad():void {
			_cancelled = true;
			_loading = false;
			closePendingLoaders();
			Logger.log("HOST", "Launch cancelled by user.");
		}

		public function unloadCurrent():void {
			_loading = false;
			_cancelled = false;
			closePendingLoaders();

			if (_webView != null) {
				try {
					_webView.stage = null;
					_webView.dispose();
				} catch (err:Error) {
					Logger.warn("HOST", "WebView dispose warning: " + err.message);
				}
				_webView = null;
			}

			if (_activeContent != null && _activeContent.parent != null) {
				try {
					_activeContent.parent.removeChild(_activeContent);
				} catch (err2:Error) {
					Logger.warn("HOST", "Remove child warning: " + err2.message);
				}
			}
			_activeContent = null;

			if (_activeLoader != null) {
				try {
					_activeLoader.unloadAndStop(true);
				} catch (err3:Error) {
					Logger.warn("HOST", "Loader unload warning: " + err3.message);
				}
				_activeLoader = null;
			}

			_activeGame = null;

			try {
				System.gc();
			} catch (err4:Error) {
				// GC hint only available in debug players; ignore on release.
			}
		}

		public function updateWebViewViewport(topInsetPx:Number):void {
			if (_webView == null || _stage == null) {
				return;
			}
			var w:Number = Math.max(100, _stage.stageWidth);
			var h:Number = Math.max(100, _stage.stageHeight - topInsetPx);
			_webView.viewPort = new Rectangle(0, topInsetPx, w, h);
		}

		public function reloadWebView():void {
			if (_webView != null) {
				_webView.reload();
			}
		}

		/**
		 * Mirrors Artix Game Launcher's Clear Cache feature for native iOS storage.
		 */
		public function clearCache():int {
			var removed:int = 0;
			try {
				var cacheDir:File = File.cacheDirectory;
				if (cacheDir.exists) {
					var files:Array = cacheDir.getDirectoryListing();
					for (var i:int = 0; i < files.length; i++) {
						var f:File = files[i] as File;
						try {
							if (f.isDirectory) {
								f.deleteDirectory(true);
							} else {
								f.deleteFile();
							}
							removed++;
						} catch (innerErr:Error) {
							// Skip locked runtime files.
						}
					}
				}
			} catch (err:Error) {
				Logger.warn("CACHE", "Cache cleanup partial: " + err.message);
			}
			Logger.log("CACHE", "Cleared " + removed + " cached items.");
			return removed;
		}

		private function startAQWLiveFlow(entry:GameEntry):void {
			emitProgress("Connecting to Artix Servers...", 0.05, "Checking latest AQW build");
			_versionLoader = new URLLoader();
			_versionLoader.dataFormat = URLLoaderDataFormat.TEXT;
			_versionLoader.addEventListener(Event.COMPLETE, onAQWVersionComplete);
			_versionLoader.addEventListener(IOErrorEvent.IO_ERROR, onDownloadIOError);
			_versionLoader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onDownloadSecurityError);

			try {
				_versionLoader.load(buildLauncherRequest(GameCatalog.AQW_VERSION_API + "?ver=" + new Date().time));
			} catch (err:Error) {
				failLoad("Connection Failed", err.message);
			}
		}

		private function onAQWVersionComplete(event:Event):void {
			if (_cancelled) {
				return;
			}
			try {
				var raw:String = String(_versionLoader.data);
				_versionLoader = null;
				_aqwVersionData = JSON.parse(raw);

				var sFile:String = String(_aqwVersionData.sFile);
				if (!/^[A-Za-z0-9_.-]+\.swf$/.test(sFile)) {
					throw new Error("Unexpected game client filename from Artix API: " + sFile);
				}

				if (onVersionInfo != null) {
					onVersionInfo(_aqwVersionData);
				}

				var swfUrl:String = GameCatalog.AQW_BASE_URL + "gamefiles/" + sFile +
					"?ver=" + encodeURIComponent(String(_aqwVersionData.sVersion));

				Logger.log("AQW", "Downloading official client " + sFile + " (" + _aqwVersionData.sVersion + ")");
				downloadSWFBytes(swfUrl, _activeGame);
			} catch (err:Error) {
				failLoad("Version Check Failed", err.message);
			}
		}

		private function downloadSWFBytes(url:String, entry:GameEntry):void {
			emitProgress("Downloading " + entry.shortName + "...", 0.12, url);

			_binaryLoader = new URLLoader();
			_binaryLoader.dataFormat = URLLoaderDataFormat.BINARY;
			_binaryLoader.addEventListener(ProgressEvent.PROGRESS, onBinaryProgress);
			_binaryLoader.addEventListener(Event.COMPLETE, onBinaryComplete);
			_binaryLoader.addEventListener(IOErrorEvent.IO_ERROR, onDownloadIOError);
			_binaryLoader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onDownloadSecurityError);

			try {
				_binaryLoader.load(buildLauncherRequest(url));
			} catch (err:Error) {
				failLoad("Download Error", err.message);
			}
		}

		private function onBinaryProgress(event:ProgressEvent):void {
			if (_cancelled) {
				return;
			}
			var pct:Number = event.bytesTotal > 0 ? (event.bytesLoaded / event.bytesTotal) : 0.25;
			var kbLoaded:int = Math.round(event.bytesLoaded / 1024);
			var kbTotal:int = Math.round(event.bytesTotal / 1024);
			var detail:String = kbTotal > 0
				? (kbLoaded + " KB / " + kbTotal + " KB")
				: (kbLoaded + " KB downloaded");
			emitProgress("Downloading " + (_activeGame ? _activeGame.shortName : "Game") + "...", 0.12 + pct * 0.78, detail);
		}

		private function onBinaryComplete(event:Event):void {
			if (_cancelled) {
				return;
			}
			try {
				var bytes:ByteArray = _binaryLoader.data as ByteArray;
				_binaryLoader = null;

				if (bytes == null || bytes.length < 8 ||
					(bytes[0] != 0x46 && bytes[0] != 0x43 && bytes[0] != 0x5A) ||
					bytes[1] != 0x57 || bytes[2] != 0x53) {
					throw new Error("Downloaded payload is not a valid SWF (header check failed).");
				}

				emitProgress("Initializing Native AVM2 Runtime...", 0.94, Math.round(bytes.length / 1024) + " KB loaded");
				Logger.log("HOST", "SWF bytes verified (" + bytes.length + " bytes). Importing into AVM2...");

				_activeLoader = new Loader();
				_activeLoader.contentLoaderInfo.addEventListener(Event.COMPLETE, onSWFInitialized);
				_activeLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, onDownloadIOError);
				_activeLoader.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onDownloadSecurityError);
				_activeLoader.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onGameUncaughtError);

				var isAQW:Boolean = (_activeGame != null && _activeGame.engine == GameEntry.ENGINE_AQW_LIVE);
				var targetDomain:ApplicationDomain = isAQW
					? ApplicationDomain.currentDomain
					: new ApplicationDomain(ApplicationDomain.currentDomain);

				var context:LoaderContext = new LoaderContext(false, targetDomain);
				context.allowCodeImport = true;
				if (isAQW) {
					context.parameters = { isweb: "false", dosignup: "false", sLang: "" };
				}

				_activeLoader.loadBytes(bytes, context);
			} catch (err:Error) {
				failLoad("Runtime Import Failed", err.message);
			}
		}

		private function onSWFInitialized(event:Event):void {
			if (_cancelled) {
				unloadCurrent();
				return;
			}

			try {
				var content:DisplayObject = _activeLoader.content;
				if (content == null) {
					throw new Error("SWF loaded without a root DisplayObject.");
				}

				if (_activeGame != null && _activeGame.engine == GameEntry.ENGINE_AQW_LIVE) {
					injectAQWLauncherParams(content as MovieClip);
				}

				content.x = 0;
				content.y = 0;
				content.scrollRect = null;

				// Fit non-960x550 AS3 titles cleanly inside the 960x550 logical viewport
				if (_activeGame != null && _activeGame.engine == GameEntry.ENGINE_AS3_SWF) {
					var sx:Number = 960 / _activeGame.nativeWidth;
					var sy:Number = 550 / _activeGame.nativeHeight;
					var fit:Number = Math.min(sx, sy);
					content.scaleX = fit;
					content.scaleY = fit;
					content.x = Math.round((960 - _activeGame.nativeWidth * fit) * 0.5);
					content.y = Math.round((550 - _activeGame.nativeHeight * fit) * 0.5);
				}

				_activeContent = content;
				_stage.addChildAt(_activeContent, 0);
				_loading = false;

				Logger.log("HOST", _activeGame.name + " attached at stage[0]. Ready.");
				if (onGameReady != null) {
					onGameReady(_activeGame, _activeContent, false);
				}
			} catch (err:Error) {
				failLoad("Game Startup Failed", err.message);
			}
		}

		/**
		 * Mirrors Artix's official Loader3 / Loader4 bootstrap parameters so the
		 * live AQW client connects cleanly over HTTPS from the app:/ domain.
		 */
		private function injectAQWLauncherParams(game:MovieClip):void {
			if (game == null || _aqwVersionData == null) {
				return;
			}

			var params:Object = game["params"];
			if (params == null) {
				params = {};
				game["params"] = params;
			}

			params.sURL = GameCatalog.AQW_BASE_URL;
			params.sFilePath = GameCatalog.AQW_BASE_URL + "gamefiles/";
			params.sTitle = _aqwVersionData.sTitle;
			params.vars = _aqwVersionData;
			params.isWeb = false;
			params.doSignup = false;
			params.isEU = String(_aqwVersionData.isEU) == "true";
			params.test = false;
			params.loginURL = GameCatalog.AQW_LOGIN_API;
			params.sBG = _aqwVersionData.sBG;
			params.sLang = "";

			game["titleDomain"] = ApplicationDomain.currentDomain;
			Logger.log("AQW", "Injected official launcher params (sURL=" + params.sURL + ", sBG=" + params.sBG + ")");
		}

		private function launchEmbeddedWebView(entry:GameEntry):void {
			if (!StageWebView.isSupported) {
				failLoad("WebView Unavailable", "Embedded StageWebView is not supported on this runtime.");
				return;
			}
			try {
				_webView = new StageWebView(true);
				_webView.stage = _stage;
				updateWebViewViewport(52);
				_webView.addEventListener(ErrorEvent.ERROR, function (e:ErrorEvent):void {
					Logger.warn("WEBVIEW", "WebView error: " + e.text);
				});
				_webView.loadURL(entry.url);
				Logger.log("WEBVIEW", "Opened " + entry.url);
				if (onGameReady != null) {
					onGameReady(entry, null, true);
				}
			} catch (err:Error) {
				failLoad("Embedded WebView Error", err.message);
			}
		}

		private function launchNativeAppHandoff(entry:GameEntry):void {
			try {
				navigateToURL(new URLRequest(entry.url));
				Logger.log("HANDOFF", "Opened URL scheme: " + entry.url);
			} catch (err:Error) {
				if (entry.fallbackUrl != "") {
					try {
						navigateToURL(new URLRequest(entry.fallbackUrl));
					} catch (err2:Error) {
						failLoad("App Launch Failed", err2.message);
					}
				}
			}
			_activeGame = null;
		}

		private function buildLauncherRequest(url:String):URLRequest {
			var req:URLRequest = new URLRequest(url);
			req.requestHeaders = [
				new URLRequestHeader("artixmode", "launcher")
			];
			return req;
		}

		private function onDownloadIOError(event:IOErrorEvent):void {
			failLoad("Network Error", "Could not reach Artix servers.\n\nCheck your Wi-Fi or cellular connection and try again.\n(" + event.text + ")");
		}

		private function onDownloadSecurityError(event:SecurityErrorEvent):void {
			failLoad("Security Sandbox Error", event.text);
		}

		private function onGameUncaughtError(event:UncaughtErrorEvent):void {
			event.preventDefault();
			var msg:String = event.error is Error ? Error(event.error).message : String(event.error);
			Logger.warn("GAME-ERR", msg);
		}

		private function emitProgress(phase:String, percent:Number, detail:String):void {
			if (onProgress != null) {
				onProgress(phase, percent, detail);
			}
		}

		private function failLoad(title:String, detail:String):void {
			_loading = false;
			closePendingLoaders();
			Logger.error("HOST", title + ": " + detail);
			if (onError != null) {
				onError(title, detail);
			}
		}

		private function closePendingLoaders():void {
			if (_versionLoader != null) {
				try { _versionLoader.close(); } catch (e1:Error) {}
				_versionLoader = null;
			}
			if (_binaryLoader != null) {
				try { _binaryLoader.close(); } catch (e2:Error) {}
				_binaryLoader = null;
			}
		}

	}

}
