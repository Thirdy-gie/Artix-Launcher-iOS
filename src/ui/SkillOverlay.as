package ui {

	import config.SettingsStore;

	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.events.MouseEvent;
	import flash.events.TouchEvent;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;
	import flash.ui.Multitouch;
	import flash.utils.setTimeout;

	/**
	 * Ergonomic right-thumb mobile skill cluster for AQW slots 1-6.
	 * Supports both Classic (beveled square) and Infinity (circular rune ring) styles.
	 */
	public class SkillOverlay extends Sprite {

		private static const LABELS:Array = ["AA", "2", "3", "4", "5", "POT"];
		private static const ACCENTS:Array = [
			0xE74C3C, // Auto Attack
			0xF5B041, // Skill 2
			0x38BDF8, // Skill 3
			0xA855F7, // Skill 4
			0xF97316, // Skill 5
			0x2ECC71  // Potion / 6
		];

		public var editLocked:Boolean = false;
		public var onSkillTap:Function; // function(slot:int):void

		private var _style:int = SettingsStore.SKILL_STYLE_INFINITY;
		private var _pads:Vector.<Sprite> = new Vector.<Sprite>();

		public function SkillOverlay() {
			_style = SettingsStore.getInt(SettingsStore.KEY_SKILL_STYLE, SettingsStore.SKILL_STYLE_INFINITY);
			rebuildPads();
		}

		public function setStyle(style:int):void {
			_style = style;
			rebuildPads();
		}

		private function rebuildPads():void {
			while (numChildren > 0) {
				removeChildAt(0);
			}
			_pads.length = 0;

			// Ergonomic 2-row staggered combat arc for right thumb:
			// Top row: [2] [3] [4]
			// Bot row: [AA] [5] [POT]
			var positions:Array = [
				{ slot: 1, x: 0,   y: 56, r: 25 }, // AA (largest thumb anchor)
				{ slot: 2, x: 14,  y: 0,  r: 22 },
				{ slot: 3, x: 66,  y: -6, r: 22 },
				{ slot: 4, x: 118, y: 0,  r: 22 },
				{ slot: 5, x: 64,  y: 54, r: 22 },
				{ slot: 6, x: 118, y: 54, r: 20 }  // Potion
			];

			for (var i:int = 0; i < positions.length; i++) {
				var cfg:Object = positions[i];
				var pad:Sprite = createPad(cfg.slot, cfg.r);
				pad.x = cfg.x;
				pad.y = cfg.y;
				addChild(pad);
				_pads.push(pad);
			}
		}

		private function createPad(slot:int, radius:Number):Sprite {
			var pad:Sprite = new Sprite();
			pad.buttonMode = true;
			pad.mouseChildren = false;

			var accent:uint = uint(ACCENTS[slot - 1]);
			drawPadVisual(pad, radius, accent, false);

			var label:String = String(LABELS[slot - 1]);
			var tf:TextField = Theme.createText(label, slot == 1 || slot == 6 ? 11 : 15, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, radius * 2);
			tf.x = -radius;
			tf.y = -Math.round(tf.textHeight * 0.5) - 2;
			pad.addChild(tf);

			var trigger:Function = function ():void {
				if (editLocked) {
					return;
				}
				drawPadVisual(pad, radius, accent, true);
				setTimeout(function ():void {
					drawPadVisual(pad, radius, accent, false);
				}, 130);
				if (onSkillTap != null) {
					onSkillTap(slot);
				}
			};

			if (Multitouch.supportsTouchEvents) {
				pad.addEventListener(TouchEvent.TOUCH_BEGIN, function (e:TouchEvent):void {
					e.stopImmediatePropagation();
					trigger();
				}, false, 0, true);
			} else {
				pad.addEventListener(MouseEvent.MOUSE_DOWN, function (e:MouseEvent):void {
					e.stopImmediatePropagation();
					trigger();
				}, false, 0, true);
			}

			return pad;
		}

		private function drawPadVisual(pad:Sprite, radius:Number, accent:uint, pressed:Boolean):void {
			var g:Graphics = pad.graphics;
			g.clear();

			var bg:uint = pressed ? accent : 0x0C111C;
			var bgAlpha:Number = pressed ? 0.78 : 0.72;

			if (_style == SettingsStore.SKILL_STYLE_INFINITY) {
				g.lineStyle(2.4, accent, pressed ? 1.0 : 0.85);
				g.beginFill(bg, bgAlpha);
				g.drawCircle(0, 0, radius);
				g.endFill();

				g.lineStyle(1, 0xFFFFFF, 0.18);
				g.drawCircle(0, 0, radius - 4);
			} else {
				var s:Number = radius * 1.9;
				var half:Number = s * 0.5;
				Theme.drawRoundedCard(g, -half, -half, s, s, 10, bg, bgAlpha, accent, 0.85, 2);
			}
		}

	}

}
