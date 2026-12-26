package config {

	import flash.net.SharedObject;

	public class SettingsStore {

		private static const SAVE_NAME:String = "artix_mobile_launcher_v1";

		public static const KEY_FPS:String = "fps";
		public static const KEY_QUALITY:String = "quality";
		public static const KEY_SCALE_MODE:String = "scale_mode";
		public static const KEY_ORIENTATION:String = "orientation";
		public static const KEY_KEEP_AWAKE:String = "keep_awake";

		public static const KEY_SHOW_JOYSTICK:String = "show_joystick";
		public static const KEY_SLOW_WALK:String = "slow_walk";
		public static const KEY_JOYSTICK_DASH:String = "joystick_dash";
		public static const KEY_SHOW_SKILL_PADS:String = "show_skill_pads";
		public static const KEY_SKILL_STYLE:String = "skill_style";
		public static const KEY_SHOW_SHORTCUTS:String = "show_shortcuts";
		public static const KEY_HUD_OPACITY:String = "hud_opacity";
		public static const KEY_SNAP_TO_GRID:String = "snap_to_grid";

		public static const KEY_HIDE_PLAYERS:String = "hide_players";
		public static const KEY_SHOW_FPS_PILL:String = "show_fps_pill";
		public static const KEY_SHOW_DEBUG:String = "show_debug";
		public static const KEY_LAST_GAME:String = "last_game";

		public static const SKILL_STYLE_CLASSIC:int = 0;
		public static const SKILL_STYLE_INFINITY:int = 1;

		public static const SCALE_FIT:int = 0;
		public static const SCALE_FILL:int = 1;

		private static var _so:SharedObject;

		private static function get store():SharedObject {
			if (_so == null) {
				try {
					_so = SharedObject.getLocal(SAVE_NAME);
				} catch (err:Error) {
					_so = null;
				}
			}
			return _so;
		}

		public static function getBool(key:String, fallback:Boolean):Boolean {
			var s:SharedObject = store;
			if (s != null && s.data.hasOwnProperty(key)) {
				return Boolean(s.data[key]);
			}
			return fallback;
		}

		public static function setBool(key:String, value:Boolean):void {
			var s:SharedObject = store;
			if (s != null) {
				s.data[key] = value;
				safeFlush(s);
			}
		}

		public static function getInt(key:String, fallback:int):int {
			var s:SharedObject = store;
			if (s != null && s.data.hasOwnProperty(key)) {
				return int(s.data[key]);
			}
			return fallback;
		}

		public static function setInt(key:String, value:int):void {
			var s:SharedObject = store;
			if (s != null) {
				s.data[key] = value;
				safeFlush(s);
			}
		}

		public static function getNumber(key:String, fallback:Number):Number {
			var s:SharedObject = store;
			if (s != null && s.data.hasOwnProperty(key)) {
				var v:Number = Number(s.data[key]);
				if (!isNaN(v)) {
					return v;
				}
			}
			return fallback;
		}

		public static function setNumber(key:String, value:Number):void {
			var s:SharedObject = store;
			if (s != null) {
				s.data[key] = value;
				safeFlush(s);
			}
		}

		public static function getString(key:String, fallback:String = ""):String {
			var s:SharedObject = store;
			if (s != null && s.data.hasOwnProperty(key)) {
				return String(s.data[key]);
			}
			return fallback;
		}

		public static function setString(key:String, value:String):void {
			var s:SharedObject = store;
			if (s != null) {
				s.data[key] = value;
				safeFlush(s);
			}
		}

		public static function saveWidgetLayout(widgetId:String, x:Number, y:Number, scale:Number):void {
			var s:SharedObject = store;
			if (s != null) {
				s.data["layout_" + widgetId] = { x: x, y: y, scale: scale };
				safeFlush(s);
			}
		}

		public static function loadWidgetLayout(widgetId:String):Object {
			var s:SharedObject = store;
			if (s != null && s.data.hasOwnProperty("layout_" + widgetId)) {
				return s.data["layout_" + widgetId];
			}
			return null;
		}

		public static function clearWidgetLayouts():void {
			var s:SharedObject = store;
			if (s == null) {
				return;
			}
			var keys:Array = [];
			for (var k:String in s.data) {
				if (k.indexOf("layout_") == 0) {
					keys.push(k);
				}
			}
			for (var i:int = 0; i < keys.length; i++) {
				delete s.data[keys[i]];
			}
			safeFlush(s);
		}

		public static function clearAll():void {
			var s:SharedObject = store;
			if (s != null) {
				s.clear();
				safeFlush(s);
			}
		}

		private static function safeFlush(s:SharedObject):void {
			try {
				s.flush();
			} catch (err:Error) {
				// Ignore flush errors on restricted storage.
			}
		}

	}

}
