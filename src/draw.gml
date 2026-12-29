// The HUD uses the terrain colors directly. The full map tints its terrain
// and needs the RGB layer after that pass, regardless of the editor switch.
function painter_Compose(_c) {
    if (!surface_exists(_c.layer)) {
        _c.layer = surface_create(_c.w,_c.h);
        _c.upload = true;
    }
    if (_c.upload) {
        buffer_set_surface(_c.pixels,_c.layer,0);
        _c.upload = false;
    }
    if (painter_OpenMap()) return;
    if (!surface_exists(_c.view)) _c.view = surface_create(_c.w,_c.h);
    _c.original = _c.map.surfaceWorld;
    surface_copy(_c.view,0,0,_c.original);
    surface_set_target(_c.view);
    draw_surface_ext(_c.layer,0,0,1,1,0,c_white,1);
    surface_reset_target();
    _c.map.surfaceWorld = _c.view;
}

function painter_DrawMap(_c,_z) {
    var _m = _c.map, _scale = _m.scale;
    // Leave the native island title in front when dragging art to the top.
    var _mid = display_get_gui_width()/2;
    var _top = clamp(ceil((40*_z-_m.y)/_scale),0,_c.h);
    var _left = clamp(floor((_mid-80*_z-_m.x)/_scale),0,_c.w);
    var _right = clamp(ceil((_mid+80*_z-_m.x)/_scale),0,_c.w);
    if (_top>0 && _left>0)
        draw_surface_part_ext(_c.layer,0,0,_left,_top,_m.x,_m.y,_scale,_scale,c_white,1);
    if (_top>0 && _right<_c.w)
        draw_surface_part_ext(_c.layer,_right,0,_c.w-_right,_top,_m.x+_right*_scale,_m.y,_scale,_scale,c_white,1);
    if (_top<_c.h)
        draw_surface_part_ext(_c.layer,0,_top,_c.w,_c.h-_top,_m.x,_m.y+_top*_scale,_scale,_scale,c_white,1);
    // Same full-map bounds and origin as the native map. Never run the
    // interactive teleport pass here (painter_OpenMap excludes that screen).
    _m.draw_markers(undefined,undefined,undefined,undefined,_m.x,_m.y);
    _m.draw_entities(undefined,undefined,undefined,undefined,_m.x,_m.y);
}

function painter_Frame(_r,_border,_inside) {
    painter_UIFill(_r,_border);
    painter_UIFill([_r[0]+2,_r[1]+2,_r[2]-4,_r[3]-4],_inside);
}

function painter_DrawDialog(_s,_d,_cn,_z,_gold) {
    var _p = _d.panel, _x = _p[0], _y = _p[1], _u = _s.pointer;
    GUI.DrawContainer(_x,_y,_p[2],_p[3],_s.skin,_z,false);
    GUI.DrawText(_x+16*_z,_y+18*_z,_cn?"地图上色":"Map color",4,_gold,1,1.23*_z);
    var _count = array_length(_d.targets);
    var _tiles = string(_count)+(_cn?" 格":(_count==1?" tile":" tiles"));
    GUI.DrawText(_x+166*_z,_y+18*_z,_tiles,6,c_white,1,_z);
    var _labels = ["R","G","B"], _colors = [make_color_rgb(255,136,135),make_color_rgb(144,236,171),make_color_rgb(142,192,255)];
    for (var _n=0; _n<3; _n++) {
        var _r = _d.fields[_n], _cx = _r[0]+_r[2]/2, _focus = _n==_d.focus;
        GUI.DrawText(_cx,_y+33*_z,_labels[_n],5,_colors[_n],1,1.12*_z);
        var _value = _d.values[_n], _bad = _value=="" || real(_value)>255;
        var _edge = _focus || painter_Hit(_u.mx,_u.my,_r) ? _gold : make_color_rgb(122,99,146);
        painter_Frame(_r,_bad?_colors[0]:_edge,_focus && _d.replace ? make_color_rgb(79,62,102) : make_color_rgb(36,28,54));
        GUI.DrawText(_cx,_r[1]+11*_z,_value,5,c_white,1,1.18*_z);
    }
    var _rgb = painter_RGB(_d);
    if (_rgb>=0) painter_Frame(_d.preview,make_color_rgb(34,24,47),_rgb);
    else GUI.DrawText(_x+91*_z,_y+76*_z,_cn?"请输入 0 到 255":"Enter 0-255",5,_colors[0],1,_z);
    painter_UIButton(_u,_d.cancel,_cn?"取消":"Cancel",1.08*_z);
    painter_UIButton(_u,_d.apply,_cn?"上色":"Apply",1.08*_z,_rgb>=0);
}

function painter_Outline(_m,_b,_gold) {
    var _z = _m.scale;
    var _x = round(_m.x+min(_b.i,_b.a)*_z), _y = round(_m.y+min(_b.j,_b.b)*_z);
    var _right = round(_m.x+(max(_b.i,_b.a)+1)*_z), _bottom = round(_m.y+(max(_b.j,_b.b)+1)*_z);
    draw_set_color(c_black);
    draw_rectangle(_x-2,_y-2,_right+1,_bottom+1,true);
    draw_set_color(_gold);
    draw_rectangle(_x-1,_y-1,_right,_bottom,true);
}

function painter_Draw(_s,_c) {
    if (is_undefined(_s.toggle)) painter_Layout(_s);
    var _z = GUI_SCALE, _cn = painter_Chinese(), _font = variable_global_get("__FONTS");
    var _locale = variable_global_get("__LANG_ENUM");
    if (_cn && (_s.font!=_font.normal || _s.locale!=_locale)) {
        var _ensure = method(undefined,asset_get_index("font_ttf_ensure"));
        _ensure("绘画模式地图上色格请输入到取消选区内没有可上色的实体无法读写配色",_font.normalString);
        _s.font = _font.normal;
    }
    _s.locale = _locale;
    var _old = draw_get_color(), _alpha = draw_get_alpha();
    draw_set_color(c_white); draw_set_alpha(1);
    var _gold = make_color_rgb(251,209,137), _m = _c.map;
    if (_c.count>0 && surface_exists(_c.layer)) painter_DrawMap(_c,_z);
    if (!is_undefined(_s.dialog)) {
        var _boxes = _s.dialog.boxes;
        for (var _k=0; _k<array_length(_boxes); _k++) painter_Outline(_m,_boxes[_k],_gold);
    }
    if (!is_undefined(_s.box)) painter_Outline(_m,_s.box,_gold);
    var _r = _s.toggle, _hot = painter_Hit(_s.pointer.mx,_s.pointer.my,_r);
    GUI.DrawContainer(_r[0],_r[1],_r[2],_r[3],_s.skin,_z,false);
    GUI.DrawText(_r[0]+17*_z,_r[1]+17*_z,_cn?"绘画模式":"painter",4,_hot?_gold:c_white,1,1.08*_z);
    painter_UIDrawSwitch(_r[0]+68*_z,_r[1]+11*_z,_z,_s.enabled);
    if (_c.error!="" || _s.messageAt>get_timer()) {
        var _label = _c.error!="" ? (_cn?"无法读写配色":"Cannot access saved colors")
            : (_cn?"选区内没有可上色的实体":"No paintable tiles selected");
        GUI.DrawText(_r[0]+94*_z,_r[1]+39*_z,_label,6,_gold,1,_z);
    }
    if (!is_undefined(_s.dialog)) painter_DrawDialog(_s,_s.dialog,_cn,_z,_gold);
    draw_set_color(_old); draw_set_alpha(_alpha);
}
