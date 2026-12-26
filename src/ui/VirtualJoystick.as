package ui {

	import flash.display.Graphics;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.events.MouseEvent;
	import flash.events.TouchEvent;
	import flash.geom.Point;
	import flash.ui.Multitouch;

	/**
	 * 360-degree multi-touch virtual analog joystick with mouse fallback.
	 * Supports simultaneous movement + skill tapping via dedicated touchPointID tracking.
	 */
	public class VirtualJoystick extends Sprite {

		private static const BASE_RADIUS:Number = 56;
		private static const KNOB_RADIUS:Number = 22;
		private static const TRAVEL_LIMIT:Number = 40;

		public var dirX:Number = 0;
		public var dirY:Number = 0;
		public var editLocked:Boolean = false;

		public var onMoveTick:Function; // function(dirX:Number, dirY:Number):Boolean (returns isDashing)
		public var onStop:Function;     // function():void

		private var _base:Sprite;
		private var _knob:Sprite;
		private var _activeTouchID:int = -1;
		private var _mouseActive:Boolean = false;
		private var _isDashingVisual:Boolean = false;

		public function VirtualJoystick() {
			_base = new Sprite();
			_knob = new Sprite();
			addChild(_base);
			addChild(_knob);

			drawBase(false);
			drawKnob(false);

			addEventListener(Event.ADDED_TO_STAGE, onAddedToStage, false, 0, true);
			addEventListener(Event.REMOVED_FROM_STAGE, onRemovedFromStage, false, 0, true);
		}

		private function onAddedToStage(e:Event):void {
			if (Multitouch.supportsTouchEvents) {
				addEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin, false, 0, true);
			} else {
				addEventListener(MouseEvent.MOUSE_DOWN, onMouseDown, false, 0, true);
			}
		}

		private function onRemovedFromStage(e:Event):void {
			releaseInput();
		}

		private function drawBase(active:Boolean):void {
			var g:Graphics = _base.graphics;
			g.clear();

			// Outer ring
			g.lineStyle(2, active ? Theme.ACCENT_GOLD : 0x64748B, active ? 0.85 : 0.45);
			g.beginFill(0x0B0F18, active ? 0.55 : 0.38);
			g.drawCircle(0, 0, BASE_RADIUS);
			g.endFill();

			// Inner subtle deadzone ring
			g.lineStyle(1, 0x94A3B8, 0.25);
			g.drawCircle(0, 0, 14);

			// Directional cardinal chevrons
			g.lineStyle(0, 0, 0);
			g.beginFill(0xF8FAFC, active ? 0.42 : 0.22);
			var d:Number = BASE_RADIUS - 11;
			// Up
			g.moveTo(0, -d - 4); g.lineTo(4, -d + 2); g.lineTo(-4, -d + 2); g.lineTo(0, -d - 4);
			// Down
			g.moveTo(0, d + 4); g.lineTo(4, d - 2); g.lineTo(-4, d - 2); g.lineTo(0, d + 4);
			// Left
			g.moveTo(-d - 4, 0); g.lineTo(-d + 2, -4); g.lineTo(-d + 2, 4); g.lineTo(-d - 4, 0);
			// Right
			g.moveTo(d + 4, 0); g.lineTo(d - 2, -4); g.lineTo(d - 2, 4); g.lineTo(d + 4, 0);
			g.endFill();
		}

		private function drawKnob(dashing:Boolean):void {
			var g:Graphics = _knob.graphics;
			g.clear();

			var ringCol:uint = dashing ? Theme.ACCENT_EMERALD : Theme.ACCENT_GOLD;
			var coreCol:uint = dashing ? 0x1E8449 : Theme.ACCENT_CRIMSON;

			g.lineStyle(2.5, ringCol, 0.95);
			g.beginFill(coreCol, 0.88);
			g.drawCircle(0, 0, KNOB_RADIUS);
			g.endFill();

			g.lineStyle(0, 0, 0);
			g.beginFill(0xFFFFFF, 0.28);
			g.drawCircle(-4, -5, KNOB_RADIUS * 0.45);
			g.endFill();
		}

		private function onTouchBegin(e:TouchEvent):void {
			if (!visible || editLocked || _activeTouchID != -1) {
				return;
			}
			e.stopImmediatePropagation();
			_activeTouchID = e.touchPointID;
			drawBase(true);
			stage.addEventListener(TouchEvent.TOUCH_MOVE, onTouchMove, false, 0, true);
			stage.addEventListener(TouchEvent.TOUCH_END, onTouchEnd, false, 0, true);
			addEventListener(Event.ENTER_FRAME, onFrame, false, 0, true);
			updateFromStagePoint(e.stageX, e.stageY);
		}

		private function onTouchMove(e:TouchEvent):void {
			if (e.touchPointID != _activeTouchID) {
				return;
			}
			updateFromStagePoint(e.stageX, e.stageY);
		}

		private function onTouchEnd(e:TouchEvent):void {
			if (e.touchPointID != _activeTouchID) {
				return;
			}
			releaseInput();
		}

		private function onMouseDown(e:MouseEvent):void {
			if (!visible || editLocked || _activeTouchID != -1) {
				return;
			}
			e.stopImmediatePropagation();
			_mouseActive = true;
			drawBase(true);
			stage.addEventListener(MouseEvent.MOUSE_MOVE, onMouseMove, false, 0, true);
			stage.addEventListener(MouseEvent.MOUSE_UP, onMouseUp, false, 0, true);
			addEventListener(Event.ENTER_FRAME, onFrame, false, 0, true);
			updateFromStagePoint(e.stageX, e.stageY);
		}

		private function onMouseMove(e:MouseEvent):void {
			if (!_mouseActive) {
				return;
			}
			updateFromStagePoint(e.stageX, e.stageY);
		}

		private function onMouseUp(e:MouseEvent):void {
			if (!_mouseActive) {
				return;
			}
			releaseInput();
		}

		private function updateFromStagePoint(stageX:Number, stageY:Number):void {
			var local:Point = globalToLocal(new Point(stageX, stageY));
			var dx:Number = local.x;
			var dy:Number = local.y;
			var dist:Number = Math.sqrt(dx * dx + dy * dy);

			if (dist > TRAVEL_LIMIT) {
				dx = (dx / dist) * TRAVEL_LIMIT;
				dy = (dy / dist) * TRAVEL_LIMIT;
			}

			_knob.x = dx;
			_knob.y = dy;
			dirX = dx / TRAVEL_LIMIT;
			dirY = dy / TRAVEL_LIMIT;
		}

		private function onFrame(e:Event):void {
			if (onMoveTick != null) {
				var dashing:Boolean = Boolean(onMoveTick(dirX, dirY));
				if (dashing != _isDashingVisual) {
					_isDashingVisual = dashing;
					drawKnob(_isDashingVisual);
				}
			}
		}

		public function releaseInput():void {
			var wasActive:Boolean = (_activeTouchID != -1 || _mouseActive);
			_activeTouchID = -1;
			_mouseActive = false;

			if (stage != null) {
				stage.removeEventListener(TouchEvent.TOUCH_MOVE, onTouchMove);
				stage.removeEventListener(TouchEvent.TOUCH_END, onTouchEnd);
				stage.removeEventListener(MouseEvent.MOUSE_MOVE, onMouseMove);
				stage.removeEventListener(MouseEvent.MOUSE_UP, onMouseUp);
			}
			removeEventListener(Event.ENTER_FRAME, onFrame);

			_knob.x = 0;
			_knob.y = 0;
			dirX = 0;
			dirY = 0;
			if (_isDashingVisual) {
				_isDashingVisual = false;
				drawKnob(false);
			}
			drawBase(false);

			if (wasActive && onStop != null) {
				onStop();
			}
		}

	}

}
