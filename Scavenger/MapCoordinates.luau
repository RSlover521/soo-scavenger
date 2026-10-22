-- One north-up coordinate convention: +X east/right, -Z north/top.
local C = require(script.Parent.MapConfig)
local M = {}
function M.WorldToNormalized(position, clamp)
	local uv = Vector2.new((position.X-C.Min.X)/(C.Max.X-C.Min.X), (position.Z-C.Min.Y)/(C.Max.Y-C.Min.Y))
	local inside = uv.X>=0 and uv.X<=1 and uv.Y>=0 and uv.Y<=1
	if clamp then uv=Vector2.new(math.clamp(uv.X,0,1),math.clamp(uv.Y,0,1)) end
	return uv, inside
end
function M.NormalizedToWorld(uv, y)
	return Vector3.new(C.Min.X+uv.X*(C.Max.X-C.Min.X),y or C.PlaneY,C.Min.Y+uv.Y*(C.Max.Y-C.Min.Y))
end
function M.FitSpan(size, zoom)
	local aspect=math.max(size.X,1)/math.max(size.Y,1)
	local height=math.max(C.Max.Y-C.Min.Y,(C.Max.X-C.Min.X)/aspect)/(zoom or 1)
	return Vector2.new(height*aspect,height)
end
function M.ClampCenter(center, span)
	local function axis(value, lo, hi, extent)
		if extent>=hi-lo then return (lo+hi)/2 end
		return math.clamp(value,lo+extent/2,hi-extent/2)
	end
	return Vector2.new(axis(center.X,C.Min.X,C.Max.X,span.X),axis(center.Y,C.Min.Y,C.Max.Y,span.Y))
end
function M.WorldToView(position, center, span)
	-- Route through the shared normalized coordinate conversion.
	local uv=M.WorldToNormalized(position,false)
	local x=C.Min.X+uv.X*(C.Max.X-C.Min.X)
	local z=C.Min.Y+uv.Y*(C.Max.Y-C.Min.Y)
	return Vector2.new(0.5+(x-center.X)/span.X,0.5+(z-center.Y)/span.Y)
end
function M.FacingDegrees(look)
	return math.deg(math.atan2(look.X,-look.Z))
end
function M.ShouldShow(visibility, discovered, enabled)
	return enabled~=false and (visibility=="Public" or (visibility=="Discovered" and discovered==true))
end
function M.AllowedMarker(kind,personal)
	return kind~="Spawn" and (kind~="Extraction" or personal==true)
end
function M.ViewCamera(center, span)
	local origin=C.GeometryOrigin
	local target=Vector3.new((center.X-origin.X)*C.GeometryScale,0,(center.Y-origin.Z)*C.GeometryScale)
	local height=span.Y*C.GeometryScale/(2*math.tan(math.rad(0.5)))
	return CFrame.lookAt(target+Vector3.new(0,height,0),target,Vector3.new(0,0,-1))
end
return M
