GTNX_MATH = GTNX_MATH or {}

function GTNX_MATH.clamp(x, a, b)
  if x < a then return a end
  if x > b then return b end
  return x
end

function GTNX_MATH.round(x)
  return math.floor(x + 0.5)
end

function GTNX_MATH.lerp(a, b, t)
  return a + (b - a) * t
end
