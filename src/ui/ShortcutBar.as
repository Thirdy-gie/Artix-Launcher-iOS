package ui {

	import flash.display.Sprite;
	import flash.events.MouseEvent;
	import flash.events.TouchEvent;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;
	import flash.ui.Multitouch;

	/**
	 * Quick-action mobile shortcut strip for targeting, resting, menus, and iOS keyboard chat.
	 */
	public class ShortcutBar extends Sprite {

		public var editLocked:Boolean = false;
		public var onAction:Function; // function(actionId:String):void

		public function ShortcutBar() {
			var items:Array = [
				{ id: "target", label: "TAB",   color: 0xD93829 },
				{ id: "rest",   label: "REST",  color: 0x2ECC71 },
				{ id: "inv",    label: "INV",   color: 0x3B82F6 },
				{ id: "quest",  label: "QUEST", color: 0xF5B041 },
				{ id: "map",    label: "MAP",   color: 0x8B5CF6 },
				{ id: "chat",   label: "CHAT",  color: 0x0EA5E9 }
			];

			var cursorX:Number = 0;
			var btnW:Number = 50;
			var btnH:Number = 28;
			var gap:Number = 6;

			for (var i:int = 0; i < items.length; i++) {
				var item:Object = items[i];
				var pill:Sprite = createShortcutPill(item.id, item.label, btnW, btnH, item.color);
				pill.x = cursorX;
				pill.y = 0;
				addChild(pill);
				cursorX += btnW + gap;
			}
		}

		private function createShortcutPill(id:String, label:String, w:Number, h:Number, accent:uint):Sprite {
			var btn:Sprite = new Sprite();
			btn.buttonMode = true;
			btn.mouseChildren = false;

			Theme.drawRoundedCard(btn.graphics, 0, 0, w, h, 14, 0x0C111C, 0.78, accent, 0.85, 1.5);

			var tf:TextField = Theme.createText(label, 10, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, w);
			tf.y = Math.round((h - tf.textHeight) * 0.5) - 1;
			btn.addChild(tf);

			var fire:Function = function ():void {
				if (editLocked) {
					return;
				}
				if (onAction != null) {
					onAction(id);
				}
			};

			if (Multitouch.supportsTouchEvents) {
				btn.addEventListener(TouchEvent.TOUCH_BEGIN, function (e:TouchEvent):void {
					e.stopImmediatePropagation();
					fire();
				}, false, 0, true);
			} else {
				btn.addEventListener(MouseEvent.MOUSE_DOWN, function (e:MouseEvent):void {
					e.stopImmediatePropagation();
					fire();
				}, false, 0, true);
			}

			return btn;
		}

	}

}
