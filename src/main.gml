OnModLoad(function() {
    global.__painter = {canvas:undefined, enabled:false, box:undefined, dialog:undefined, held:false,
        pointer:painter_UIPointer(), toggle:undefined, last:-1, messageAt:0, font:undefined, locale:-1,
        skin:asset_get_index("sprGUI9SliceShop"), online:method(undefined,asset_get_index("net_is_connected"))};
});

OnInteractableCreate(function(_id,_i,_j) { painter_Change(_id,_i,_j,false); });
OnInteractableDestroy(function(_id,_i,_j) { painter_Change(_id,_i,_j,true); });

OnModUpdate(function() {
    var _s = global.__painter, _c = _s.canvas, _player = MY_PLAYER;
    if (!instance_exists(_player) || !MINIMAP.initialized || !surface_exists(MINIMAP.surfaceWorld)
        || _player.netRegion!=WORLD.currentRegion || _s.online()) {
        painter_Free(_c); _s.canvas = undefined;
        painter_Close(_s);
        return;
    }
    if (_player.isDead) { painter_Close(_s); return; }
    var _r = _player.netRegion;
    if (is_undefined(_c) || _c.world!=WORLD || _c.map!=MINIMAP || _c.region!=_r || _c.fog!=MINIMAP.bufferExplored[_r]) {
        painter_Close(_s);
        painter_Free(_c);
        _c = painter_Load(_r);
        _s.canvas = _c;
    }
    if (_c.count>0) painter_UpdateCells(_c);
    if (painter_OpenMap()) painter_Edit(_s,_c);
    else if (_s.enabled || _s.held) painter_Close(_s);
    painter_Save(_c);
});

OnModDrawGUI(function() {
    var _c = global.__painter.canvas;
    if (!is_undefined(_c) && _c.count>0 && _c.map==MINIMAP && surface_exists(MINIMAP.surfaceWorld))
        painter_Compose(_c);
});

OnModDrawGUIEnd(function() {
    var _s = global.__painter, _c = _s.canvas;
    if (is_undefined(_c)) return;
    if (_c.original!=-1) {
        _c.map.surfaceWorld = _c.original;
        _c.original = -1;
    }
    if (painter_OpenMap()) painter_Draw(_s,_c);
});
