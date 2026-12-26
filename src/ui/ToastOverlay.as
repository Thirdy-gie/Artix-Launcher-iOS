package ui {

	import flash.display.Sprite;
	import flash.events.Event;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;
	import flash.utils.getTimer;

	public class ToastOverlay extends Sprite {

		private var _box:Sprite;
		private var _label:TextField;
		private var _hideAt:int = 0;

		public function ToastOverlay() {
			mouseEnabled = false;
			mouseChildren = false;

			_box = new Sprite();
			_box.visible = false;
			addChild(_box);

			_label = Theme.createText("", 13, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, 420);
			_box.addChild(_label);
		}

		public function show(message:String, accentColor:uint = 0xF5B041, durationMs:int = 2600):void {
			_label.text = message;
			var w:Number = Math.min(520, Math.max(180, _label.textWidth + 36));
			var h:Number = 34;

			_label.width = w;
			_label.x = 0;
			_label.y = Math.round((h - _label.textHeight) * 0.5) - 2;

			_box.graphics.clear();
			Theme.drawRoundedCard(_box.graphics, 0, 0, w, h, 17, 0x0E1420, 0.94, accentColor, 0.9, 1.4);

			_box.x = Math.round((Theme.LOGICAL_WIDTH - w) * 0.5);
			_box.y = 14;
			_box.alpha = 1.0;
			_box.visible = true;

			_hideAt = getTimer() + durationMs;
			removeEventListener(Event.ENTER_FRAME, onTick);
			addEventListener(Event.ENTER_FRAME, onTick, false, 0, true);
		}

		private function onTick(e:Event):void {
			var remaining:int = _hideAt - getTimer();
			if (remaining <= 0) {
				_box.visible = false;
				removeEventListener(Event.ENTER_FRAME, onTick);
			} else if (remaining < 400) {
				_box.alpha = remaining / 400;
			}
		}

	}

}
