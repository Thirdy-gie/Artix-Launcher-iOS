package ui {

	import flash.display.Sprite;
	import flash.events.MouseEvent;
	import flash.text.TextField;
	import flash.text.TextFormatAlign;

	/**
	 * Compact top navigation bar shown above embedded StageWebView games (e.g. IdleQuest).
	 */
	public class WebViewBar extends Sprite {

		public var onBackToHub:Function;
		public var onReload:Function;

		private var _titleText:TextField;

		public function WebViewBar() {
			visible = false;

			graphics.beginFill(Theme.BG_SURFACE, 1.0);
			graphics.drawRect(0, 0, Theme.LOGICAL_WIDTH, 46);
			graphics.endFill();

			graphics.lineStyle(1, Theme.BORDER_SUBTLE, 0.9);
			graphics.moveTo(0, 46);
			graphics.lineTo(Theme.LOGICAL_WIDTH, 46);

			var backBtn:Sprite = Theme.createPillButton("← Launcher Hub", 124, 28, Theme.ACCENT_CRIMSON, 0xFFFFFF, 11, Theme.ACCENT_GOLD, 0.75);
			backBtn.x = Theme.SAFE_MARGIN_X;
			backBtn.y = 9;
			backBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onBackToHub != null) onBackToHub();
			});
			addChild(backBtn);

			_titleText = Theme.createText("IdleQuest", 14, Theme.TEXT_PRIMARY, true, TextFormatAlign.CENTER, 400);
			_titleText.x = Math.round((Theme.LOGICAL_WIDTH - 400) * 0.5);
			_titleText.y = 14;
			addChild(_titleText);

			var reloadBtn:Sprite = Theme.createPillButton("Reload", 76, 28, Theme.BG_ELEVATED, Theme.TEXT_PRIMARY, 11, Theme.BORDER_SUBTLE, 0.9);
			reloadBtn.x = Theme.LOGICAL_WIDTH - Theme.SAFE_MARGIN_X - 76;
			reloadBtn.y = 9;
			reloadBtn.addEventListener(MouseEvent.CLICK, function (e:MouseEvent):void {
				if (onReload != null) onReload();
			});
			addChild(reloadBtn);
		}

		public function showFor(title:String):void {
			_titleText.text = title;
			visible = true;
		}

		public function hide():void {
			visible = false;
		}

	}

}
