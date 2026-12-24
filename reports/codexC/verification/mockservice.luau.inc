local scheduler={spawn=function(fn,...) fn(...) end,wait=function() end}
local content={fromObject=function(x) return x end}
local stats={tiles={},normal=false,ships=0,sea=0}
local service={}
function service:CreateEditableMesh()
    local mesh={n=0,f=0,u=0,c=0}
    function mesh:AddVertex(p) self.n+=1 return self.n end
    function mesh:AddUV(p) self.u+=1 return self.u end
    function mesh:AddColor() self.c+=1 return self.c end
    function mesh:AddTriangle(a,b,c)
        assert(a and b and c and a~=b and b~=c and a~=c)
        self.f+=1
        return self.f
    end
    function mesh:SetFaceUVs(_,t) assert(#t==3) end
    function mesh:SetFaceColors(_,t) assert(#t==3) end
    function mesh:SetPosition(i,p) assert(i<=self.n and math.abs(p.X)<=240 and math.abs(p.Z)<=240) self.positions[i]=p end
    function mesh:SetColor() end
    function mesh:SetUV() end
    return mesh
end
function service:CreateMeshPartAsync(mesh)
    assert(mesh.n>0 and mesh.n==mesh.u)
    if mesh.c>0 then
        assert(mesh.f>0 and mesh.n==mesh.c)
        mesh.positions={}
        table.insert(stats.tiles,mesh)
        stats.sea+=mesh.f
    else
        stats.ships+=mesh.f
    end
    mesh.part=rb.Instance.new("MeshPart")
    return mesh.part
end
function service:CreateEditableImage()
    return {Size=rb.Vector2.new(128,128),WritePixelsBuffer=function(_,_,_,data)
        assert(buffer.len(data)==65536)
        stats.normal=true
    end}
end
function service:CreateSurfaceAppearanceAsync(map)
    assert(map.NormalMap)
    return rb.Instance.new("SurfaceAppearance")
end
services.AssetService=service
