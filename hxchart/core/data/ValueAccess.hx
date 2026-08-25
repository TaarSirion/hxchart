package hxchart.core.data;

import hxchart.core.axis.AxisTypes;

/**
 * The kind of values an axis holds. Determines how values are converted.
 */
enum ValueKind {
	Numeric;
	Categoric;
	Temporal;
}

/**
 * Type-class providing type-specific operations for a trail's axis value type (T).
 *
 * Haxe erases type parameters, so a generic trail that must handle Float/String/Date
 * converts values through this interface instead of `Std.isOfType` + `cast`.
 * The concrete instance is chosen once, from the axis kind, when the trail is built,
 * so the hot data/positioning paths stay cast-free.
 */
interface ValueAccess<T> {
	public var kind:ValueKind;
	/** Numeric representation: Float -> itself, Date -> getTime(). */
	public function toNumber(v:T):Float;
	/** String representation: String -> itself, others -> Std.string. */
	public function toLabel(v:T):String;
	/** Date representation: Date -> itself. */
	public function toDate(v:T):Date;
	/** A neutral/zero value of type T (0.0, "", epoch). */
	public function zero():T;
}

class FloatValueAccess implements ValueAccess<Float> {
	public var kind:ValueKind = Numeric;
	public function new() {}
	public function toNumber(v:Float):Float return v;
	public function toLabel(v:Float):String return Std.string(v);
	public function toDate(v:Float):Date return Date.fromTime(v);
	public function zero():Float return 0.0;
}

class StringValueAccess implements ValueAccess<String> {
	public var kind:ValueKind = Categoric;
	public function new() {}
	public function toNumber(v:String):Float return Std.parseFloat(v);
	public function toLabel(v:String):String return v;
	public function toDate(v:String):Date return Date.fromString(v);
	public function zero():String return "";
}

class DateValueAccess implements ValueAccess<Date> {
	public var kind:ValueKind = Temporal;
	public function new() {}
	public function toNumber(v:Date):Float return v.getTime();
	public function toLabel(v:Date):String return Std.string(v);
	public function toDate(v:Date):Date return v;
	public function zero():Date return Date.fromTime(0);
}

/**
 * Resolves the concrete `ValueAccess` instance for a type parameter from the axis kind.
 * This is the single place in the core that casts a generic type parameter to a concrete
 * value type; everything downstream dispatches through the returned interface.
 */
class ValueAccessFactory {
	public static function fromAxisType<T>(type:AxisTypes):ValueAccess<T> {
		return switch (type) {
			case linear: cast new FloatValueAccess();
			case date: cast new DateValueAccess();
			case categorical: cast new StringValueAccess();
		};
	}

	/**
	 * Like `fromAxisType`, but infers the type parameter `T` from a typed array.
	 * Useful when the axis kind is known but there is no typed assignment target
	 * (e.g. inside a generic method).
	 */
	public static function fromArray<T>(arr:Array<T>, type:AxisTypes):ValueAccess<T> {
		return fromAxisType(type);
	}
}
