package config {

	public class GameEntry {

		public static const ENGINE_AQW_LIVE:String = "aqw_live";
		public static const ENGINE_AS3_SWF:String = "as3_swf";
		public static const ENGINE_WEBVIEW:String = "webview";
		public static const ENGINE_IOS_APP:String = "ios_app";
		public static const ENGINE_LEGACY_AS2:String = "legacy_as2";

		public var id:String;
		public var name:String;
		public var shortName:String;
		public var subtitle:String;
		public var badge:String;
		public var engine:String;
		public var url:String;
		public var fallbackUrl:String;
		public var nativeWidth:int;
		public var nativeHeight:int;
		public var accentColor:uint;
		public var secondaryColor:uint;
		public var featured:Boolean;
		public var supportsTouchHUD:Boolean;
		public var description:String;

		public function GameEntry(
			id:String,
			name:String,
			shortName:String,
			subtitle:String,
			badge:String,
			engine:String,
			url:String,
			nativeWidth:int,
			nativeHeight:int,
			accentColor:uint,
			secondaryColor:uint,
			featured:Boolean,
			supportsTouchHUD:Boolean,
			description:String,
			fallbackUrl:String = ""
		) {
			this.id = id;
			this.name = name;
			this.shortName = shortName;
			this.subtitle = subtitle;
			this.badge = badge;
			this.engine = engine;
			this.url = url;
			this.fallbackUrl = fallbackUrl;
			this.nativeWidth = nativeWidth;
			this.nativeHeight = nativeHeight;
			this.accentColor = accentColor;
			this.secondaryColor = secondaryColor;
			this.featured = featured;
			this.supportsTouchHUD = supportsTouchHUD;
			this.description = description;
		}

		public function get isNativePlayableOnIOS():Boolean {
			return engine == ENGINE_AQW_LIVE ||
				engine == ENGINE_AS3_SWF ||
				engine == ENGINE_WEBVIEW ||
				engine == ENGINE_IOS_APP;
		}

	}

}
