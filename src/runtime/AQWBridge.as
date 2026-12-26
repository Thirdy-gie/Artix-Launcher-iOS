package runtime {

	import config.SettingsStore;

	import flash.display.DisplayObject;
	import flash.display.InteractiveObject;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	import flash.display.Stage;
	import flash.events.KeyboardEvent;
	import flash.events.MouseEvent;
	import flash.geom.Point;
	import flash.ui.Keyboard;
	import flash.utils.getTimer;

	import util.Logger;

	/**
	 * Safe, zero-patch runtime bridge into the official live AQW MovieClip.
	 * All dynamic lookups are guarded so Artix client updates never crash the launcher.
	 */
	public class AQWBridge {

		private static const SEND_EVERY_N_FRAMES:int = 5;
		private static const WALK_STEP_DISTANCE:Number = 80;
		private static const WALK_MAX_THRESHOLD:Number = 0.65;
		private static const DASH_THRESHOLD:Number = 0.85;
		private static const DASH_COOLDOWN_MS:int = 1000;

		private var _stage:Stage;
		private var _game:MovieClip;
		private var _frameTick:int = 0;
		private var _lastMovePoint:Point;
		private var _lastDashTime:int = 0;
		private var _playersHidden:Boolean = false;

		public function AQWBridge(stageRef:Stage) {
			_stage = stageRef;
		}

		public function attach(gameClip:MovieClip):void {
			_game = gameClip;
			_frameTick = 0;
			_lastMovePoint = null;
			_playersHidden = SettingsStore.getBool(SettingsStore.KEY_HIDE_PLAYERS, false);
		}

		public function detach():void {
			stopWalking();
			_game = null;
		}

		public function get isInWorld():Boolean {
			try {
				return _game != null && _game["world"] != null && _game["world"]["myAvatar"] != null;
			} catch (err:Error) {
				return false;
			}
		}

		/**
		 * Called every frame while the virtual analog joystick is deflected.
		 * Returns true when dashing so the joystick can show visual feedback.
		 */
		public function updateJoystickWalk(dirX:Number, dirY:Number):Boolean {
			if (!isInWorld) {
				return false;
			}

			var mag:Number = Math.sqrt(dirX * dirX + dirY * dirY);
			if (mag < 0.08) {
				return false;
			}

			var dashingNow:Boolean = false;

			try {
				var world:* = _game["world"];
				var myAvatar:* = world.myAvatar;
				var pMC:MovieClip = myAvatar.pMC as MovieClip;
				if (pMC == null) {
					return false;
				}

				if (world.isMoveOK != null && !world.isMoveOK(myAvatar.dataLeaf)) {
					return false;
				}
				if (world.hasOwnProperty("bitWalk") && !Boolean(world.bitWalk)) {
					return false;
				}

				var angle:Number = Math.atan2(dirY, dirX);
				var baseSpeed:Number = Number(world.WALKSPEED);
				if (isNaN(baseSpeed) || baseSpeed <= 0) {
					baseSpeed = 8;
				}

				var slowWalk:Boolean = SettingsStore.getBool(SettingsStore.KEY_SLOW_WALK, false);
				var dashEnabled:Boolean = SettingsStore.getBool(SettingsStore.KEY_JOYSTICK_DASH, false);
				var moveSpeed:Number = baseSpeed;

				if (mag < WALK_MAX_THRESHOLD && slowWalk) {
					moveSpeed = Math.max(baseSpeed * 0.35, baseSpeed * (mag / WALK_MAX_THRESHOLD));
				} else if (dashEnabled && mag >= DASH_THRESHOLD) {
					dashingNow = true;
					var now:int = getTimer();
					if (!world.justRan2 && (now - _lastDashTime >= DASH_COOLDOWN_MS)) {
						var pName:String = myAvatar.pnm;
						var dashCost:Number = 100;
						if (world.uoTree != null && world.uoTree[pName] != null && world.uoTree[pName].sta != null) {
							dashCost = Number(world.uoTree[pName].sta.$dsh) || 100;
						}
						if (myAvatar.dataLeaf != null && Number(myAvatar.dataLeaf.intSP) >= dashCost) {
							_game["pDash"] = true;
							_lastDashTime = now;
						}
					}
				}

				if (_game["pDash"] && !world.justRan2) {
					world.justRan2 = true;
					_game["pDash"] = false;
				}

				if (world.justRan2) {
					moveSpeed = baseSpeed * 3;
					dashingNow = true;
				}

				world.speed2 = moveSpeed;

				var localX:Number = pMC.x + Math.cos(angle) * WALK_STEP_DISTANCE;
				var localY:Number = pMC.y + Math.sin(angle) * WALK_STEP_DISTANCE;

				var charsLayer:Sprite = world.CHARS as Sprite;
				if (charsLayer != null) {
					var stagePt:Point = charsLayer.localToGlobal(new Point(localX, localY));
					if (stagePt.x < 4 || stagePt.x > 956 || stagePt.y < 4 || stagePt.y > 546) {
						return dashingNow;
					}
				}

				if (_frameTick == 0) {
					var mvPt:Point = pMC.simulateTo != null
						? pMC.simulateTo(localX, localY, moveSpeed)
						: new Point(localX, localY);

					if (mvPt != null) {
						_lastMovePoint = mvPt;
						pMC.walkTo(mvPt.x, mvPt.y, moveSpeed);
					}
				}

				_frameTick++;
				if (_frameTick >= SEND_EVERY_N_FRAMES) {
					_frameTick = 0;
					if (_lastMovePoint != null && world.moveRequest != null) {
						world.moveRequest({
							mc: pMC,
							tx: _lastMovePoint.x,
							ty: _lastMovePoint.y,
							sp: moveSpeed
						});
					}
				}
			} catch (err:Error) {
				// Ignore transient state errors during map transitions.
			}

			return dashingNow;
		}

		public function stopWalking():void {
			_frameTick = 0;
			_lastMovePoint = null;
			try {
				if (isInWorld && _game["world"].myAvatar.pMC != null) {
					_game["world"].myAvatar.pMC.stopWalking();
				}
			} catch (err:Error) {
				// Ignore during unload.
			}
		}

		/**
		 * Triggers AQW skill slot 1..6 (1 = Auto Attack, 2-5 = Class Skills, 6 = Potion/Scroll).
		 */
		public function triggerSkill(slot:int):void {
			if (slot < 1 || slot > 6) {
				return;
			}

			// Primary: direct click on actBar icon for instant response regardless of focus
			var clicked:Boolean = false;
			try {
				if (_game != null && _game["ui"] != null && _game["ui"].mcInterface != null && _game["ui"].mcInterface.actBar != null) {
					var actBar:Sprite = _game["ui"].mcInterface.actBar as Sprite;
					var icon:DisplayObject = actBar.getChildByName("i" + slot);
					if (icon != null) {
						icon.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false));
						clicked = true;
					}
				}
			} catch (err:Error) {
				clicked = false;
			}

			// Fallback: keyboard hotkey '1'..'6'
			if (!clicked) {
				var keyCode:uint = 48 + slot; // Keyboard.NUMBER_1 = 49
				sendKeyTap(keyCode, keyCode);
			}
		}

		public function targetNextMonster():void {
			try {
				if (isInWorld && _game["world"].targetNext != null) {
					_game["world"].targetNext();
					return;
				}
			} catch (err:Error) {}
			sendKeyTap(Keyboard.TAB, 9);
		}

		public function triggerRest():void {
			sendKeyTap(Keyboard.T, 116);
		}

		public function toggleInventory():void {
			sendKeyTap(Keyboard.I, 105);
		}

		public function toggleQuests():void {
			sendKeyTap(Keyboard.L, 108);
		}

		public function toggleMap():void {
			sendKeyTap(Keyboard.M, 109);
		}

		public function toggleCharacterSheet():void {
			sendKeyTap(Keyboard.C, 99);
		}

		public function toggleCancelTarget():void {
			sendKeyTap(Keyboard.ESCAPE, 27);
		}

		/**
		 * Focuses AQW's chat box (or login input) to summon the native iOS soft keyboard cleanly.
		 */
		public function summonChatKeyboard():void {
			try {
				if (_game != null && _game["ui"] != null && _game["ui"].mcInterface != null) {
					var te:InteractiveObject = _game["ui"].mcInterface.te as InteractiveObject;
					if (te != null && _stage != null) {
						_stage.focus = te;
						if (te.hasOwnProperty("requestSoftKeyboard")) {
							te["requestSoftKeyboard"]();
						}
						return;
					}
				}
			} catch (err:Error) {
				Logger.warn("AQW", "Chat focus fallback: " + err.message);
			}
			sendKeyTap(Keyboard.ENTER, 13);
		}

		public function dismissKeyboard():void {
			if (_stage != null) {
				_stage.focus = null;
			}
		}

		/**
		 * Hides other players' avatars for huge FPS gains on iPhone XR in crowded maps.
		 */
		public function setHideOtherPlayers(hide:Boolean):void {
			_playersHidden = hide;
			SettingsStore.setBool(SettingsStore.KEY_HIDE_PLAYERS, hide);
			applyHideOtherPlayers();
		}

		public function applyHideOtherPlayers():void {
			if (!isInWorld) {
				return;
			}
			try {
				var world:* = _game["world"];
				var myName:String = String(world.myAvatar.pnm).toLowerCase();
				var avatars:Object = world.avatars;
				for (var key:String in avatars) {
					var av:* = avatars[key];
					if (av != null && av.pMC != null && String(av.pnm).toLowerCase() != myName) {
						av.pMC.visible = !_playersHidden;
					}
				}
			} catch (err:Error) {
				// Ignore during room loads.
			}
		}

		private function sendKeyTap(keyCode:uint, charCode:uint):void {
			if (_stage == null) {
				return;
			}
			try {
				_stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, charCode, keyCode));
				_stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, charCode, keyCode));
			} catch (err:Error) {
				Logger.warn("INPUT", "Key dispatch error: " + err.message);
			}
		}

	}

}
