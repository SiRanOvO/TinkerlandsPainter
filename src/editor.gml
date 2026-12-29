function painter_OpenMap() {
    return MINIMAP.fullscreen && !MINIMAP.teleportMode && !instance_exists(objGUITextInput)
        && !instance_exists(objGUIMenuController);
}

function painter_Close(_s) {
    _s.box = undefined; _s.dialog = undefined;
    _s.held = false; _s.enabled = false; _s.messageAt = 0;
}

function painter_Layout(_s) {
    var _z = GUI_SCALE, _w = display_get_gui_width();
    _s.toggle = [_w-116*_z,5*_z,108*_z,34*_z];
    var _d = _s.dialog;
    if (is_undefined(_d)) return;
    var _x = _d.left ? 10*_z : _w-192*_z, _y = 132*_z;
    _d.panel = [_x,_y,182*_z,122*_z];
    _d.fields = [];
    for (var _k=0; _k<3; _k++) array_push(_d.fields,[_x+(12+55*_k)*_z,_y+42*_z,48*_z,22*_z]);
    _d.preview = [_x+12*_z,_y+70*_z,158*_z,12*_z];
    _d.cancel = [_x+12*_z,_y+89*_z,76*_z,22*_z];
    _d.apply = [_x+94*_z,_y+89*_z,76*_z,22*_z];
}

function painter_RGB(_d) {
    var _v = _d.values;
    for (var _k=0; _k<3; _k++) if (_v[_k]=="" || real(_v[_k])>255) return -1;
    return make_color_rgb(real(_v[0]),real(_v[1]),real(_v[2]));
}

function painter_NewDialog(_s,_c,_b,_p) {
    var _rgb = _s.last;
    if (_c.count>0) {
        var _pixel = buffer_peek(_c.pixels,_p*4,buffer_u32);
        if (_pixel!=0) _rgb = _pixel-4278190080;
    }
    if (_rgb<0) _rgb = surface_getpixel(_c.map.surfaceWorld,_p mod _c.w,floor(_p/_c.w));
    return {targets:[], selected:{}, boxes:[], focus:0, replace:true,
        left:_c.map.x+(_b.i+_b.a+1)*0.5*_c.map.scale>display_get_gui_width()/2,
        values:[string(color_get_red(_rgb)),string(color_get_green(_rgb)),string(color_get_blue(_rgb))]};
}

// A drag is temporary. Each release adds only new cells to the current edit.
function painter_Choose(_s,_c) {
    var _b = _s.box, _cells = painter_Targets(_c,_b);
    _s.box = undefined;
    if (array_length(_cells)==0) {
        if (is_undefined(_s.dialog)) _s.messageAt = get_timer()+1600000;
        return;
    }
    if (is_undefined(_s.dialog)) {
        _s.dialog = painter_NewDialog(_s,_c,_b,_cells[0]);
        painter_Layout(_s);
    }
    var _d = _s.dialog, _before = array_length(_d.targets);
    for (var _n=0; _n<array_length(_cells); _n++) {
        var _p = _cells[_n], _key = string(_p);
        if (variable_struct_exists(_d.selected,_key)) continue;
        variable_struct_set(_d.selected,_key,true);
        array_push(_d.targets,_p);
    }
    if (array_length(_d.targets)>_before) array_push(_d.boxes,_b);
}

function painter_Key(_key) {
    if (!keyboard_check_pressed(_key)) return false;
    keyboard_clear(_key);
    return true;
}

function painter_Number(_d) {
    if (painter_Key(vk_tab)) {
        _d.focus = (_d.focus+(keyboard_check(vk_shift)?2:1)) mod 3;
        _d.replace = true;
    }
    var _n = _d.focus, _v = _d.values[_n];
    if (painter_Key(vk_backspace) || painter_Key(vk_delete)) {
        _d.values[_n] = _d.replace ? "" : string_copy(_v,1,max(0,string_length(_v)-1));
        _d.replace = false;
    }
    for (var _digit=0; _digit<=9; _digit++) {
        if (!painter_Key(48+_digit) && !painter_Key(vk_numpad0+_digit)) continue;
        if (_d.replace || _v=="0") _v = "";
        _d.replace = false;
        if (string_length(_v)<3) _d.values[_n] = _v+string(_digit);
        break;
    }
}

function painter_Dialog(_s,_c,_click) {
    var _d = _s.dialog, _u = _s.pointer;
    if (_click && painter_Hit(_u.mx,_u.my,_d.cancel)) {
        _s.dialog = undefined; _s.box = undefined;
        return;
    }
    if (_click) {
        for (var _k=0; _k<3; _k++) if (painter_Hit(_u.mx,_u.my,_d.fields[_k])) {
            _d.focus = _k; _d.replace = true;
        }
    }
    painter_Number(_d);
    if (painter_Key(vk_enter) || (_click && painter_Hit(_u.mx,_u.my,_d.apply))) {
        var _rgb = painter_RGB(_d);
        if (_rgb<0) return;
        painter_Apply(_c,_d.targets,_rgb);
        _s.last = _rgb; _s.dialog = undefined; _s.box = undefined;
    }
}

// Consume captured gestures through release. Ordinary left drags stay native.
function painter_BlockLeft() {
    painter_ClearActions(["__K_MENU_LEFT_CLICK","__K_MENU_LEFT_CLICK_PRESSED","__K_MENU_LEFT_CLICK_RELEASED",
        "__K_USE_ITEM","__K_USE_ITEM_PRESSED","__K_USE_ITEM_RELEASED"]);
    mouse_clear(mb_left);
}

function painter_BlockRight() {
    painter_ClearActions(["__K_MENU_RIGHT_CLICK","__K_MENU_RIGHT_CLICK_PRESSED","__K_MENU_RIGHT_CLICK_RELEASED",
        "__K_USE_ITEM_ALT","__K_USE_ITEM_ALT_PRESSED","__K_USE_ITEM_ALT_RELEASED"]);
    mouse_clear(mb_right);
}

function painter_Edit(_s,_c) {
    painter_Layout(_s);
    var _u = _s.pointer;
    _u.mx = variable_global_get("__MOUSE_WINDOW_X__"); _u.my = variable_global_get("__MOUSE_WINDOW_Y__");
    var _left = mouse_check_button_pressed(mb_left) || variable_global_get("__K_MENU_LEFT_CLICK_PRESSED");
    var _up = mouse_check_button_released(mb_left) || variable_global_get("__K_MENU_LEFT_CLICK_RELEASED");
    var _editing = !is_undefined(_s.dialog);
    var _toggle = painter_Hit(_u.mx,_u.my,_s.toggle);
    var _panel = _editing && painter_Hit(_u.mx,_u.my,_s.dialog.panel);
    var _click = _left && !_s.held;
    if (_click && (_panel || _toggle)) _s.held = true;
    if (_s.held && (_left || _up || mouse_check_button(mb_left) || variable_global_get("__K_MENU_LEFT_CLICK")))
        painter_BlockLeft();
    // mouse_clear can report an idle frame even while the button is still down.
    if (_up) _s.held = false;
    if (_click && _toggle) {
        if (_s.enabled) painter_Close(_s);
        else if (_c.error=="") _s.enabled = true;
        _s.held = !_up;
        return;
    }
    if (!_s.enabled) return;
    var _right = mouse_check_button_pressed(mb_right) || variable_global_get("__K_MENU_RIGHT_CLICK_PRESSED");
    var _holding = mouse_check_button(mb_right) || variable_global_get("__K_MENU_RIGHT_CLICK");
    var _released = mouse_check_button_released(mb_right) || variable_global_get("__K_MENU_RIGHT_CLICK_RELEASED");
    if (_right || _holding || _released) painter_BlockRight();
    if (_editing || !is_undefined(_s.box)) {
        if (painter_Key(vk_escape) || variable_global_get("__K_CANCEL_PRESSED")) {
            painter_ClearActions(["__K_CANCEL_PRESSED","__K_PAUSE_PRESSED","__K_MAP_PRESSED"]);
            _s.box = undefined; _s.dialog = undefined;
            return;
        }
    }
    if (_panel) painter_ClearActions(["__K_MAP_ZOOM_IN_PRESSED","__K_MAP_ZOOM_OUT_PRESSED"]);
    var _m = _c.map;
    var _i = floor((_u.mx-_m.x)/_m.scale), _j = floor((_u.my-_m.y)/_m.scale);
    if (_right && is_undefined(_s.box) && !_toggle && !_panel && _i>=0 && _i<_c.w && _j>=0 && _j<_c.h) {
        _s.messageAt = 0;
        _s.box = {i:_i,j:_j,a:_i,b:_j};
    }
    if (!is_undefined(_s.box)) {
        _s.box.a = clamp(_i,0,_c.w-1); _s.box.b = clamp(_j,0,_c.h-1);
        if (_released) painter_Choose(_s,_c);
    } else if (_editing) painter_Dialog(_s,_c,_click);
}
