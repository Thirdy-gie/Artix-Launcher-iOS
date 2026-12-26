package ui {

	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.text.AntiAliasType;
	import flash.text.TextField;
	import flash.text.TextFieldAutoSize;
	import flash.text.TextFormat;
	import flash.text.TextFormatAlign;

	public class Theme {

		// Obsidian & Artix Crimson/Gold Palette
		public static const BG_DEEP:uint = 0x090C12;
		public static const BG_SURFACE:uint = 0x111722;
		public static const BG_CARD:uint = 0x161E2E;
		public static const BG_CARD_HOVER:uint = 0x1D283D;
		public static const BG_ELEVATED:uint = 0x1F2A40;

		public static const BORDER_SUBTLE:uint = 0x26324A;
		public static const BORDER_ACTIVE:uint = 0xD93829;

		public static const ACCENT_CRIMSON:uint = 0xD93829;
		public static const ACCENT_CRIMSON_DARK:uint = 0x992016;
		public static const ACCENT_GOLD:uint = 0xF5B041;
		public static const ACCENT_EMERALD:uint = 0x2ECC71;
		public static const ACCENT_CYAN:uint = 0x38BDF8;
		public static const ACCENT_MUTED:uint = 0x64748B;

		public static const TEXT_PRIMARY:uint = 0xF8FAFC;
		public static const TEXT_SECONDARY:uint = 0x94A3B8;
		public static const TEXT_DIM:uint = 0x64748B;

		public static const LOGICAL_WIDTH:int = 960;
		public static const LOGICAL_HEIGHT:int = 550;

		// Safe-area horizontal inset for iPhone XR / Notch / Dynamic Island in landscape
		public static const SAFE_MARGIN_X:int = 38;
		public static const SAFE_MARGIN_Y:int = 14;

		public static function createText(
			text:String,
			size:int = 14,
			color:uint = 0xF8FAFC,
			bold:Boolean = false,
			align:String = "left",
			width:Number = 0,
			multiline:Boolean = false
		):TextField {
			var tf:TextField = new TextField();
			tf.antiAliasType = AntiAliasType.ADVANCED;
			tf.selectable = false;
			tf.mouseEnabled = false;
			tf.multiline = multiline;
			tf.wordWrap = multiline;

			var fmt:TextFormat = new TextFormat("_sans", size, color, bold);
			fmt.align = align;
			tf.defaultTextFormat = fmt;
			tf.text = text;

			if (width > 0) {
				tf.width = width;
				tf.height = multiline ? (tf.textHeight + 8) : (size + 10);
			} else {
				tf.autoSize = TextFieldAutoSize.LEFT;
			}

			return tf;
		}

		public static function drawRoundedCard(
			g:Graphics,
			x:Number,
			y:Number,
			w:Number,
			h:Number,
			radius:Number,
			fillColor:uint,
			fillAlpha:Number = 1.0,
			borderColor:uint = 0x26324A,
			borderAlpha:Number = 0.85,
			borderThickness:Number = 1
		):void {
			if (borderThickness > 0 && borderAlpha > 0) {
				g.lineStyle(borderThickness, borderColor, borderAlpha, true);
			} else {
				g.lineStyle(0, 0, 0);
			}
			g.beginFill(fillColor, fillAlpha);
			g.drawRoundRect(x, y, w, h, radius, radius);
			g.endFill();
		}

		/**
		 * Draws a crisp vector Artix-inspired Flame/Dragon Crest emblem.
		 */
		public static function createEmblem(size:Number, primaryColor:uint = 0xD93829, accentColor:uint = 0xF5B041):Sprite {
			var s:Sprite = new Sprite();
			var g:Graphics = s.graphics;
			var half:Number = size * 0.5;

			// Shield backdrop
			g.lineStyle(Math.max(1.2, size * 0.05), accentColor, 0.9);
			g.beginFill(primaryColor, 1);
			g.moveTo(half, size * 0.04);
			g.lineTo(size * 0.90, size * 0.22);
			g.lineTo(size * 0.82, size * 0.72);
			g.lineTo(half, size * 0.96);
			g.lineTo(size * 0.18, size * 0.72);
			g.lineTo(size * 0.10, size * 0.22);
			g.lineTo(half, size * 0.04);
			g.endFill();

			// Inner stylized 'A' sword/crest
			g.lineStyle(0, 0, 0);
			g.beginFill(0xFFFFFF, 0.95);
			g.moveTo(half, size * 0.20);
			g.lineTo(size * 0.72, size * 0.74);
			g.lineTo(size * 0.60, size * 0.74);
			g.lineTo(size * 0.55, size * 0.60);
			g.lineTo(size * 0.45, size * 0.60);
			g.lineTo(size * 0.40, size * 0.74);
			g.lineTo(size * 0.28, size * 0.74);
			g.lineTo(half, size * 0.20);
			g.endFill();

			// Center diamond cutout in gold
			g.beginFill(accentColor, 1);
			g.moveTo(half, size * 0.36);
			g.lineTo(size * 0.54, size * 0.51);
			g.lineTo(half, size * 0.56);
			g.lineTo(size * 0.46, size * 0.51);
			g.lineTo(half, size * 0.36);
			g.endFill();

			return s;
		}

		public static function createPillButton(
			label:String,
			w:Number,
			h:Number,
			fillColor:uint = 0xD93829,
			textColor:uint = 0xFFFFFF,
			fontSize:int = 13,
			borderColor:uint = 0xF5B041,
			borderAlpha:Number = 0.0
		):Sprite {
			var btn:Sprite = new Sprite();
			btn.buttonMode = true;
			btn.useHandCursor = true;
			btn.mouseChildren = false;

			drawRoundedCard(btn.graphics, 0, 0, w, h, h * 0.45, fillColor, 1.0, borderColor, borderAlpha, borderAlpha > 0 ? 1.2 : 0);

			// Top subtle highlight
			btn.graphics.lineStyle(0, 0, 0);
			btn.graphics.beginFill(0xFFFFFF, 0.12);
			btn.graphics.drawRoundRect(2, 2, w - 4, h * 0.42, h * 0.4, h * 0.4);
			btn.graphics.endFill();

			var tf:TextField = createText(label, fontSize, textColor, true, TextFormatAlign.CENTER, w);
			tf.y = Math.round((h - tf.textHeight) * 0.5) - 2;
			btn.addChild(tf);

			return btn;
		}

	}

}
