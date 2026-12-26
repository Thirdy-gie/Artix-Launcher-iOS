package util {

	import flash.filesystem.File;
	import flash.filesystem.FileMode;
	import flash.filesystem.FileStream;

	public class Logger {

		private static const MAX_LINES:int = 120;
		private static var _lines:Vector.<String> = new Vector.<String>();
		private static var _listeners:Vector.<Function> = new Vector.<Function>();

		public static function log(category:String, message:String):void {
			append("INFO", category, message);
		}

		public static function warn(category:String, message:String):void {
			append("WARN", category, message);
		}

		public static function error(category:String, message:String):void {
			append("ERR ", category, message);
		}

		public static function getLines():Vector.<String> {
			return _lines;
		}

		public static function getText():String {
			var out:String = "";
			for (var i:int = 0; i < _lines.length; i++) {
				out += _lines[i] + "\n";
			}
			return out;
		}

		public static function addListener(fn:Function):void {
			if (_listeners.indexOf(fn) == -1) {
				_listeners.push(fn);
			}
		}

		public static function removeListener(fn:Function):void {
			var idx:int = _listeners.indexOf(fn);
			if (idx != -1) {
				_listeners.splice(idx, 1);
			}
		}

		public static function clearLogFile():void {
			_lines.length = 0;
			try {
				var f:File = File.documentsDirectory.resolvePath("artix-launcher.log");
				if (f.exists) {
					f.deleteFile();
				}
			} catch (err:Error) {
				// Non-fatal
			}
			notifyListeners();
		}

		private static function append(level:String, category:String, message:String):void {
			var now:Date = new Date();
			var hh:String = pad2(now.hours);
			var mm:String = pad2(now.minutes);
			var ss:String = pad2(now.seconds);
			var line:String = "[" + hh + ":" + mm + ":" + ss + "] " + level + " [" + category + "] " + message;

			trace(line);
			_lines.push(line);
			if (_lines.length > MAX_LINES) {
				_lines.shift();
			}

			try {
				var file:File = File.documentsDirectory.resolvePath("artix-launcher.log");
				var stream:FileStream = new FileStream();
				stream.open(file, FileMode.APPEND);
				stream.writeUTFBytes(line + "\n");
				stream.close();
			} catch (err:Error) {
				// Diagnostics must never interrupt gameplay.
			}

			notifyListeners();
		}

		private static function notifyListeners():void {
			for (var i:int = 0; i < _listeners.length; i++) {
				try {
					_listeners[i]();
				} catch (err:Error) {
					// Ignore listener errors.
				}
			}
		}

		private static function pad2(n:int):String {
			return n < 10 ? ("0" + n) : String(n);
		}

	}

}
