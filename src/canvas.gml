// A stored pixel belongs to either a floor or the object covering that floor.
// Only stable content keys and RGB values travel with the island.
function painter_Free(_c) {
    if (is_undefined(_c)) return;
    if (buffer_exists(_c.pixels)) buffer_delete(_c.pixels);
    if (surface_exists(_c.layer)) surface_free(_c.layer);
    if (surface_exists(_c.view)) surface_free(_c.view);
}

function painter_Load(_r) {
    var _area = WORLD.regions[_r], _key = "map/" + string(_r);
    var _c = {world:WORLD, map:MINIMAP, region:_r, w:_area.width, h:_area.height,
        fog:MINIMAP.bufferExplored[_r], tiles:variable_global_get("WORLD_BUFFER_TILE_ID")[_r],
        occupied:variable_global_get("WORLD_BUFFER_INTERACTABLE_INTERACT_ID")[_r],
        blocks:variable_global_get("WORLD_BUFFER_BLOCK_ID")[_r],
        objects:variable_global_get("__DB_INTERACTABLE"), walls:variable_global_get("__DB_BLOCK"),
        sizes:variable_global_get("__STR_E_INTERACTABLE_DATA"), floors:[], cells:{}, record:_key,
        count:0, pixels:-1, layer:-1, view:-1, original:-1, upload:false, dirty:false,
        first:_area.width*_area.height, last:-1, stamp:-1, events:{}, pending:false, error:""};
    var _db = variable_global_get("__DB_TILE"), _tf = variable_global_get("__STR_E_TILE_DATA");
    _c.floors = array_create(array_length(_db), "");
    for (var _i=1; _i<array_length(_db); _i++) {
        var _tile = _db[_i];
        if (is_array(_tile) && (_tile[_tf.is_house_floor] || _tile[_tf.is_ship_floor] || _tile[_tf.key]=="road_stone"))
            _c.floors[_i] = _tile[_tf.key];
    }
    var _row = painter_ReadRecord("island", _key);
    if (_row.status=="missing") return _c;
    if (_row.status!="ok") _c.error = _row.status;
    else if (_row.version!=1 || _row.data.w!=_c.w || _row.data.h!=_c.h) _c.error = "different map layout";
    if (_c.error!="") {
        show_debug_message("painter: map record left unchanged (" + _c.error + ")");
        return _c;
    }
    _c.cells = _row.data.cells;
    _c.count = variable_struct_names_count(_c.cells);
    painter_Refresh(_c);
    return _c;
}

function painter_Save(_c) {
    if (!_c.dirty || _c.error!="") return;
    var _result = painter_WriteRecord("island", _c.record, 1, {w:_c.w,h:_c.h,cells:_c.cells});
    if (_result!="ok") {
        _c.error = _result;
        show_debug_message("painter: cannot store map edits (" + _result + ")");
    }
    _c.dirty = false;
}

function painter_Floor(_c, _p) {
    return _c.floors[buffer_peek(_c.tiles, _p*2, buffer_u16)];
}

function painter_Object(_c, _p) {
    var _id = buffer_peek(_c.occupied, _p*2, buffer_u16);
    if (_id==0) return "";
    var _wall = buffer_peek(_c.blocks, _p*2, buffer_u16);
    if (_wall>0) return "wall/" + _c.walls[_wall][1];
    return _c.objects[_id][1];
}

function painter_Pixel(_c, _p, _rgb) {
    if (_c.pixels==-1) {
        _c.pixels = buffer_create(_c.w*_c.h*4, buffer_fixed, 1);
        buffer_fill(_c.pixels,0,buffer_u8,0,_c.w*_c.h*4);
    }
    buffer_poke(_c.pixels,_p*4,buffer_u32,_rgb<0 ? 0 : 4278190080+_rgb);
    _c.upload = true;
}

// Recheck both layers after a removal, including cells outside the anchor.
function painter_SyncCell(_c, _p, _destroyed) {
    var _key = string(_p), _cell = variable_struct_get(_c.cells,_key);
    if (is_undefined(_cell)) return;
    var _top = painter_Object(_c,_p);
    if (_cell.cover!="" && (_destroyed || _cell.cover!=_top)) {
        _cell.cover = ""; _cell.ink = -1; _c.dirty = true;
    }
    if (_cell.base!="" && _cell.base!=painter_Floor(_c,_p)) {
        _cell.base = ""; _cell.ground = -1; _c.dirty = true;
    }
    if (_cell.base!="") {
        _c.first = min(_c.first,_p); _c.last = max(_c.last,_p);
    } else if (_cell.cover=="") {
        variable_struct_remove(_c.cells,_key);
        _c.count--;
    }
    painter_Pixel(_c,_p,_top!="" ? _cell.ink : _cell.ground);
}

// Tile changes do not emit interactable callbacks. Check the contiguous span
// containing painted floors natively, visiting the sparse cells only on change.
function painter_Stamp(_c) {
    if (_c.last<0) return -1;
    return buffer_crc32(_c.tiles,2*_c.first,2*(_c.last-_c.first+1));
}

function painter_Refresh(_c) {
    var _keys = variable_struct_get_names(_c.cells);
    _c.first = _c.w*_c.h; _c.last = -1;
    for (var _n=0; _n<array_length(_keys); _n++) painter_SyncCell(_c,real(_keys[_n]),false);
    _c.stamp = painter_Stamp(_c);
}

function painter_Change(_id, _i, _j, _destroyed) {
    var _c = global.__painter.canvas;
    if (is_undefined(_c) || _c.count==0 || _c.world!=WORLD || _c.map!=MINIMAP
        || _c.region!=WORLD.currentRegion || !MINIMAP.initialized) return;
    var _def = _c.objects[_id];
    for (var _y=_j; _y<_j+_def[_c.sizes.height]; _y++) {
        for (var _x=_i; _x<_i+_def[_c.sizes.width]; _x++) {
            var _key = string(_y*_c.w+_x);
            if (!variable_struct_exists(_c.cells,_key)) continue;
            if (_destroyed || !variable_struct_exists(_c.events,_key)) variable_struct_set(_c.events,_key,_destroyed);
            _c.pending = true;
        }
    }
}

function painter_UpdateCells(_c) {
    if (_c.pending) {
        var _keys = variable_struct_get_names(_c.events), _map = _c.map;
        for (var _n=0; _n<array_length(_keys); _n++) {
            var _k = _keys[_n], _p = real(_k), _gone = variable_struct_get(_c.events,_k);
            if (_gone) {
                var _i = _p mod _c.w, _j = floor(_p/_c.w);
                _map.render_cell(_i,_j);
            }
            painter_SyncCell(_c,_p,_gone);
        }
        _c.events = {}; _c.pending = false;
    }
    if (_c.stamp!=painter_Stamp(_c)) painter_Refresh(_c);
}

function painter_Targets(_c, _box) {
    var _targets = [];
    for (var _j=min(_box.j,_box.b); _j<=max(_box.j,_box.b); _j++) {
        var _end = _j*_c.w+max(_box.i,_box.a);
        for (var _p=_j*_c.w+min(_box.i,_box.a); _p<=_end; _p++) {
            if (buffer_peek(_c.fog,_p*4+3,buffer_u8)!=0) continue;
            var _top = painter_Object(_c,_p);
            if (_top!="" || painter_Floor(_c,_p)!="") array_push(_targets,_p);
        }
    }
    return _targets;
}

function painter_Apply(_c, _targets, _rgb) {
    for (var _n=0; _n<array_length(_targets); _n++) {
        var _p = _targets[_n], _key = string(_p);
        var _top = painter_Object(_c,_p), _base = painter_Floor(_c,_p);
        if (_base=="" && _top=="") continue;
        var _cell = variable_struct_get(_c.cells,_key);
        if (is_undefined(_cell)) {
            _cell = {cover:"",ink:-1,base:"",ground:-1};
            variable_struct_set(_c.cells,_key,_cell); _c.count++;
        }
        if (_top!="") {
            _cell.cover = _top; _cell.ink = _rgb;
        } else {
            _cell.base = _base; _cell.ground = _rgb;
            _c.first = min(_c.first,_p); _c.last = max(_c.last,_p);
        }
        painter_Pixel(_c,_p,_rgb);
        _c.dirty = true;
    }
    _c.stamp = painter_Stamp(_c);
}
