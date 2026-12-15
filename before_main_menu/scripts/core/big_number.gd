class_name BigNumber
extends RefCounted

## Arbitrary-exponent scientific number for idle game economy scaling.
## Stored as normalized base-10 mantissa (1.0 <= abs(mantissa) < 10.0 when non-zero)
## and integer exponent.

const MAX_SAFE_INT := 9223372036854775000
const MIN_SAFE_INT := -9223372036854775000
const LOG10_LN10 := 2.302585092994046
const EPSILON := 1e-12

var mantissa: float = 0.0
var exponent: int = 0


func _init(p_mantissa: float = 0.0, p_exponent: int = 0) -> void:
	mantissa = p_mantissa
	exponent = p_exponent
	normalize()


func normalize() -> BigNumber:
	if is_nan(mantissa) or is_inf(mantissa):
		mantissa = 0.0
		exponent = 0
		return self
	if absf(mantissa) < EPSILON:
		mantissa = 0.0
		exponent = 0
		return self

	var sign_val: float = -1.0 if mantissa < 0.0 else 1.0
	var abs_m: float = absf(mantissa)
	while abs_m >= 10.0:
		abs_m *= 0.1
		exponent += 1
	while abs_m < 1.0:
		abs_m *= 10.0
		exponent -= 1
	# Guard against floating point landing right at 9.999999999999999 -> 10.0
	if abs_m >= 10.0 - 1e-12 and abs_m >= 10.0:
		abs_m *= 0.1
		exponent += 1
	mantissa = sign_val * abs_m
	return self


func clone() -> BigNumber:
	var copy := new()
	copy.mantissa = mantissa
	copy.exponent = exponent
	return copy


static func zero() -> BigNumber:
	return new(0.0, 0)


static func from_int(val: int) -> BigNumber:
	if val == 0:
		return new(0.0, 0)
	return new(float(val), 0)


static func from_float(val: float) -> BigNumber:
	if is_nan(val) or is_inf(val) or absf(val) < EPSILON:
		return new(0.0, 0)
	return new(val, 0)


static func from_string(s: String) -> BigNumber:
	var cleaned: String = s.strip_edges().replace(",", "")
	if cleaned.is_empty():
		return new(0.0, 0)

	var lower: String = cleaned.to_lower()
	var e_idx: int = lower.find("e")
	if e_idx != -1:
		var m_str: String = lower.substr(0, e_idx).strip_edges()
		var exp_str: String = lower.substr(e_idx + 1).strip_edges()
		if m_str.is_empty() or not m_str.is_valid_float():
			return new(0.0, 0)
		var m_val: float = m_str.to_float()
		var exp_val: int = exp_str.to_int() if exp_str.is_valid_int() else 0
		return new(m_val, exp_val)

	if cleaned.is_valid_int():
		# Handle arbitrarily long integer strings accurately without float precision issues first
		var neg: bool = cleaned.begins_with("-")
		var digits: String = cleaned.substr(1) if (neg or cleaned.begins_with("+")) else cleaned
		digits = digits.lstrip("0")
		if digits.is_empty():
			return new(0.0, 0)
		var exp_val: int = digits.length() - 1
		var sig: String = digits.substr(0, mini(15, digits.length()))
		var m_val: float = sig.to_float() / pow(10.0, float(sig.length() - 1))
		if neg:
			m_val = -m_val
		return new(m_val, exp_val)

	if cleaned.is_valid_float():
		return new(cleaned.to_float(), 0)

	return new(0.0, 0)


static func from_variant(v: Variant) -> BigNumber:
	if v is BigNumber:
		return (v as BigNumber).clone()
	if v is int:
		return from_int(v as int)
	if v is float:
		return from_float(v as float)
	if v is String:
		return from_string(v as String)
	return new(0.0, 0)


func is_zero() -> bool:
	return mantissa == 0.0


func is_positive() -> bool:
	return mantissa > 0.0


func _coerce(other: Variant) -> BigNumber:
	if other is BigNumber:
		return other as BigNumber
	return from_variant(other)


func add(other: Variant) -> BigNumber:
	var b := _coerce(other)
	if b.is_zero():
		return clone()
	if is_zero():
		return b.clone()

	var diff: int = exponent - b.exponent
	if diff > 15:
		return clone()
	if diff < -15:
		return b.clone()

	if diff >= 0:
		var scaled_other: float = b.mantissa * pow(10.0, float(-diff))
		return new(mantissa + scaled_other, exponent)
	else:
		var scaled_self: float = mantissa * pow(10.0, float(diff))
		return new(scaled_self + b.mantissa, b.exponent)


func sub(other: Variant) -> BigNumber:
	var b := _coerce(other)
	if b.is_zero():
		return clone()
	var neg_other := new(-b.mantissa, b.exponent)
	return add(neg_other)


func sub_clamped(other: Variant) -> BigNumber:
	var res := sub(other)
	if res.mantissa < 0.0:
		return zero()
	return res


func mul(other: Variant) -> BigNumber:
	var b := _coerce(other)
	if is_zero() or b.is_zero():
		return zero()
	return new(mantissa * b.mantissa, exponent + b.exponent)


func mul_float(f: float) -> BigNumber:
	if is_zero() or is_nan(f) or is_inf(f) or absf(f) < EPSILON:
		return zero()
	return new(mantissa * f, exponent)


func div(other: Variant) -> BigNumber:
	var b := _coerce(other)
	if is_zero() or b.is_zero():
		return zero()
	return new(mantissa / b.mantissa, exponent - b.exponent)


func pow_float(exp_val: float) -> BigNumber:
	if is_zero():
		return zero()
	if exp_val == 0.0:
		return from_int(1)
	if mantissa < 0.0:
		# Fallback for integer powers of negative numbers
		var int_exp: int = int(round(exp_val))
		if absf(exp_val - float(int_exp)) < 1e-9:
			var abs_res := new(absf(mantissa), exponent).pow_float(exp_val)
			if absi(int_exp) % 2 == 1:
				abs_res.mantissa = -abs_res.mantissa
			return abs_res
		return zero()

	var log10_val: float = (log(mantissa) / LOG10_LN10 + float(exponent)) * exp_val
	var new_exp: int = int(floor(log10_val))
	var frac: float = log10_val - float(new_exp)
	var new_m: float = pow(10.0, frac)
	return new(new_m, new_exp)


func sqrt_bn() -> BigNumber:
	if mantissa <= 0.0:
		return zero()
	var new_exp: int = exponent >> 1
	var adj_m: float = mantissa * (10.0 if (exponent & 1) != 0 else 1.0)
	return new(sqrt(adj_m), new_exp)


func floor_bn() -> BigNumber:
	if is_zero():
		return zero()
	if exponent < 0:
		return from_int(-1) if mantissa < 0.0 else zero()
	if exponent >= 15:
		return clone()
	var val: float = mantissa * pow(10.0, float(exponent))
	return from_float(floor(val))


func round5() -> BigNumber:
	if mantissa <= 0.0:
		return zero()
	if exponent < 6:
		var val: float = to_float()
		var rounded: int = maxi(5, int(round(val / 5.0)) * 5)
		return from_int(rounded)
	# Values >= 1e6: round cleanly to 4 significant digits
	var sig_m: float = round(mantissa * 1000.0) / 1000.0
	return new(sig_m, exponent)


func cmp(other: Variant) -> int:
	var b: BigNumber = _coerce(other)
	if is_zero() and b.is_zero():
		return 0
	if is_zero():
		return -1 if b.mantissa > 0.0 else 1
	if b.is_zero():
		return 1 if mantissa > 0.0 else -1

	var neg_a: bool = mantissa < 0.0
	var neg_b: bool = b.mantissa < 0.0
	if neg_a != neg_b:
		return -1 if neg_a else 1

	var mag_cmp: int = 0
	if exponent != b.exponent:
		mag_cmp = -1 if exponent < b.exponent else 1
	else:
		var diff: float = absf(mantissa) - absf(b.mantissa)
		if absf(diff) <= 1e-11:
			mag_cmp = 0
		else:
			mag_cmp = -1 if diff < 0.0 else 1

	return -mag_cmp if neg_a else mag_cmp


func gt(other: Variant) -> bool:
	return cmp(other) > 0


func gte(other: Variant) -> bool:
	return cmp(other) >= 0


func lt(other: Variant) -> bool:
	return cmp(other) < 0


func lte(other: Variant) -> bool:
	return cmp(other) <= 0


func eq(other: Variant) -> bool:
	return cmp(other) == 0


static func max_bn(a: BigNumber, b: BigNumber) -> BigNumber:
	var ba := a if a != null else zero()
	var bb := b if b != null else zero()
	return ba.clone() if ba.gte(bb) else bb.clone()


static func min_bn(a: BigNumber, b: BigNumber) -> BigNumber:
	var ba := a if a != null else zero()
	var bb := b if b != null else zero()
	return ba.clone() if ba.lte(bb) else bb.clone()


func to_int() -> int:
	if is_zero() or exponent < 0:
		return 0
	if exponent > 18:
		return MIN_SAFE_INT if mantissa < 0.0 else MAX_SAFE_INT
	var val: float = mantissa * pow(10.0, float(exponent))
	if val >= float(MAX_SAFE_INT):
		return MAX_SAFE_INT
	if val <= float(MIN_SAFE_INT):
		return MIN_SAFE_INT
	return int(round(val))


func to_float() -> float:
	if is_zero():
		return 0.0
	if exponent > 308:
		return -INF if mantissa < 0.0 else INF
	if exponent < -308:
		return 0.0
	return mantissa * pow(10.0, float(exponent))


func to_save_string() -> String:
	if is_zero():
		return "0"
	var m_str: String = "%.10f" % mantissa
	while m_str.contains(".") and m_str.ends_with("0"):
		m_str = m_str.substr(0, m_str.length() - 1)
	if m_str.ends_with("."):
		m_str = m_str.substr(0, m_str.length() - 1)
	if exponent == 0:
		return m_str
	return "%se%d" % [m_str, exponent]


func format() -> String:
	if is_zero():
		return "0"
	var neg: bool = mantissa < 0.0
	var prefix: String = "-" if neg else ""
	var abs_m: float = absf(mantissa)

	if exponent < 3:
		var small_val: int = int(round(abs_m * pow(10.0, float(exponent))))
		if small_val < 1000:
			return prefix + str(small_val)
		# Rounded up to 1000 -> promote to 1K
		return prefix + "1K"

	var tier: int = int(floor(float(exponent) / 3.0))
	var rem_exp: int = exponent - tier * 3
	var scaled: float = abs_m * pow(10.0, float(rem_exp))

	# Determine precision and check if rounding pushes scaled to >= 1000
	var decimals: int = 2 if scaled < 10.0 else (1 if scaled < 100.0 else 0)
	var factor: float = pow(10.0, float(decimals))
	var rounded_scaled: float = round(scaled * factor) / factor
	if rounded_scaled >= 1000.0:
		tier += 1
		rounded_scaled = rounded_scaled / 1000.0
		decimals = 2 if rounded_scaled < 10.0 else (1 if rounded_scaled < 100.0 else 0)

	var num_str: String = ("%." + str(decimals) + "f") % rounded_scaled
	if decimals > 0:
		while num_str.ends_with("0"):
			num_str = num_str.substr(0, num_str.length() - 1)
		if num_str.ends_with("."):
			num_str = num_str.substr(0, num_str.length() - 1)

	var suffix: String = _tier_suffix(tier)
	if suffix.is_empty():
		var sci_m: String = "%.2f" % abs_m
		while sci_m.ends_with("0"):
			sci_m = sci_m.substr(0, sci_m.length() - 1)
		if sci_m.ends_with("."):
			sci_m = sci_m.substr(0, sci_m.length() - 1)
		return "%s%se%d" % [prefix, sci_m, exponent]

	return "%s%s%s" % [prefix, num_str, suffix]


static func _tier_suffix(tier: int) -> String:
	match tier:
		1:
			return "K"
		2:
			return "M"
		3:
			return "B"
		4:
			return "T"
	if tier < 5:
		return ""
	var idx: int = tier - 5
	if idx >= 26 * 26:
		return ""
	var first_idx: int = int(idx / 26.0)
	var second_idx: int = idx % 26
	var first_char: String = char(97 + first_idx)
	var second_char: String = char(97 + second_idx)
	return first_char + second_char
