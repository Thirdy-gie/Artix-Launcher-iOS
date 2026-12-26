package config {

	public class GameCatalog {

		public static const APP_NAME:String = "Artix Mobile Launcher";
		public static const APP_VERSION:String = "1.0.0";
		public static const CLIENT_PROTOCOL_VERSION:int = 220;

		public static const AQW_BASE_URL:String = "https://game.aq.com/game/";
		public static const AQW_VERSION_API:String = AQW_BASE_URL + "api/data/gameversion";
		public static const AQW_LOGIN_API:String = AQW_BASE_URL + "api/login/now";

		private static var _games:Vector.<GameEntry>;

		public static function getGames():Vector.<GameEntry> {
			if (_games != null) {
				return _games;
			}

			_games = new <GameEntry>[
				new GameEntry(
					"aqw",
					"AdventureQuest Worlds",
					"AQW",
					"Real-Time Fantasy MMORPG",
					"NATIVE AS3",
					GameEntry.ENGINE_AQW_LIVE,
					AQW_VERSION_API,
					960,
					550,
					0xD93829,
					0xF5B041,
					true,
					true,
					"Connects directly to official Artix servers via native AVM2 runtime with 360° analog joystick, skill pads, and customizable HUD."
				),
				new GameEntry(
					"aqwtest",
					"AQW Test / PTR",
					"AQW PTR",
					"Experimental Loader Build",
					"NATIVE AS3",
					GameEntry.ENGINE_AS3_SWF,
					"https://game.aq.com/game/gamefiles/Loader_Spider.swf?ver=2003",
					960,
					550,
					0x9B59B6,
					0xE74C3C,
					false,
					true,
					"Official Artix Spider/PTR loader endpoint mirrored from Artix Game Launcher v2.2.0."
				),
				new GameEntry(
					"ed",
					"EpicDuel",
					"EpicDuel",
					"Sci-Fi PvP MMORPG",
					"NATIVE AS3",
					GameEntry.ENGINE_AS3_SWF,
					"https://epicduelstage.artix.com/omegaLoader14.swf",
					1016,
					700,
					0x2E86DE,
					0x54A0FF,
					false,
					false,
					"Loads EpicDuel's official ActionScript 3 Omega Loader natively inside the AIR runtime."
				),
				new GameEntry(
					"os",
					"OverSoul",
					"OverSoul",
					"Dark Fantasy Card Battler",
					"NATIVE AS3",
					GameEntry.ENGINE_AS3_SWF,
					"https://oversoul.artix.com/game/OSGame0_9_4g.swf",
					960,
					580,
					0x8E44AD,
					0xC39BD3,
					false,
					false,
					"Loads OverSoul's official 60 FPS ActionScript 3 client natively with direct touch input."
				),
				new GameEntry(
					"iq",
					"IdleQuest",
					"IdleQuest",
					"HTML5 Idle Adventure",
					"EMBEDDED",
					GameEntry.ENGINE_WEBVIEW,
					"https://idlequest.artix.com/game/v/7/",
					800,
					600,
					0x16A085,
					0x1ABC9C,
					false,
					false,
					"Runs inside the launcher's native embedded iOS WebView with quick return to the hub."
				),
				new GameEntry(
					"aq3d",
					"AdventureQuest 3D",
					"AQ3D",
					"Cross-Platform 3D MMORPG",
					"iOS APP",
					GameEntry.ENGINE_IOS_APP,
					"aq3d://",
					1016,
					700,
					0xE67E22,
					0xF39C12,
					false,
					false,
					"Launches the official native AdventureQuest 3D iOS app (or opens its App Store page).",
					"https://apps.apple.com/app/adventurequest-3d-mmo-rpg/id968076300"
				),
				new GameEntry(
					"df",
					"DragonFable",
					"DragonFable",
					"Story-Driven RPG (AS2)",
					"DESKTOP AS2",
					GameEntry.ENGINE_LEGACY_AS2,
					"https://play.dragonfable.com/game/DFLoader.swf?ver=2",
					1016,
					700,
					0xC0392B,
					0xE67E22,
					false,
					false,
					"Built on legacy ActionScript 2 (AVM1). Supported in the Desktop AIR build; HARMAN AIR on iOS executes AVM2/AS3 natively."
				),
				new GameEntry(
					"aq",
					"AdventureQuest",
					"AQ Classic",
					"Original BattleOn RPG (AS2)",
					"DESKTOP AS2",
					GameEntry.ENGINE_LEGACY_AS2,
					"https://aq.battleon.com/game/flash/LoaderAQ.swf",
					800,
					600,
					0xD4AC0D,
					0xF7DC6F,
					false,
					false,
					"Built on legacy ActionScript 2 (AVM1). Supported in the Desktop AIR build; HARMAN AIR on iOS executes AVM2/AS3 natively."
				),
				new GameEntry(
					"mq",
					"MechQuest",
					"MechQuest",
					"Giant Mecha RPG (AS2)",
					"DESKTOP AS2",
					GameEntry.ENGINE_LEGACY_AS2,
					"https://play.mechquest.com/game/gamefiles/MQLoader6.swf",
					1016,
					700,
					0x3498DB,
					0x85C1E9,
					false,
					false,
					"Built on legacy ActionScript 2 (AVM1). Supported in the Desktop AIR build; HARMAN AIR on iOS executes AVM2/AS3 natively."
				)
			];

			return _games;
		}

		public static function getById(id:String):GameEntry {
			var list:Vector.<GameEntry> = getGames();
			for (var i:int = 0; i < list.length; i++) {
				if (list[i].id == id) {
					return list[i];
				}
			}
			return null;
		}

	}

}
