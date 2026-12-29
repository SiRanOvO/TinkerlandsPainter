// Store only the mod's own JSON in fields already saved by the native game.
function painter_SessionReady() {
    var _p = MY_PLAYER;
    if (!instance_exists(_p) || _p.isDead || !MINIMAP.initialized || _p.netRegion != WORLD.currentRegion) return false;
    var _online = method(undefined, asset_get_index("net_is_connected"));
    return !_online();
}

function painter_RecordSlot(_scope, _key, _client = "painter") {
    if (!painter_SessionReady()) return undefined;
    var _store = variable_global_get("__WORLD_FLAGS"), _path = _scope;
    if (_scope == "player") _store = variable_global_get("__PLAYER_INFO");
    else if (_scope == "island") _path += "/" + string(WORLD.islandID) + "/" + WORLD.name;
    else if (_scope != "world") return undefined;
    var _field = _client + "@sl1_" + sha1_string_utf8(json_stringify([_path, _key]));
    return {store:_store, field:_field, pair:variable_struct_get(_store, _field)};
}

function painter_DecodeRecord(_copy) {
    if (!is_struct(_copy)) return undefined;
    var _json = variable_struct_get(_copy, "body");
    if (!is_string(_json) || variable_struct_get(_copy, "hash") != sha1_string_utf8(_json)) return undefined;
    try {
        var _row = json_parse(_json);
        if (is_struct(_row) && is_real(_row.version) && _row.version >= 1 && floor(_row.version) == _row.version
            && is_struct(_row.data)) return _row;
    } catch (_error) { return undefined; }
    return undefined;
}

function painter_ReadRecord(_scope, _key, _backup = false, _client = "painter") {
    var _slot = painter_RecordSlot(_scope, _key, _client);
    if (is_undefined(_slot)) return {status:"unavailable"};
    var _pair = _slot.pair;
    if (is_undefined(_pair)) return {status:"missing"};
    if (!is_struct(_pair)) return {status:"corrupt"};
    var _row = _backup ? undefined : painter_DecodeRecord(variable_struct_get(_pair, "current"));
    if (!is_undefined(_row)) { _row.status = "ok"; return _row; }
    var _previous = variable_struct_get(_pair, "previous");
    if (_backup && is_undefined(_previous)) return {status:"missing"};
    _row = painter_DecodeRecord(_previous);
    if (is_undefined(_row)) return {status:"corrupt"};
    _row.status = "backup";
    return _row;
}

function painter_CommitRecord(_slot, _version, _data) {
    var _json = json_stringify({version:_version, data:_data});
    var _next = {current:{body:_json, hash:sha1_string_utf8(_json)}};
    if (!is_undefined(_slot.pair)) {
        var _old = variable_struct_get(_slot.pair, "current");
        _next.previous = is_undefined(painter_DecodeRecord(_old)) ? _slot.pair.previous : _old;
    }
    variable_struct_set(_slot.store, _slot.field, _next);
    return "ok";
}

function painter_WriteRecord(_scope, _key, _version, _data, _client = "painter") {
    if (!is_struct(_data) || !is_real(_version) || _version < 1 || floor(_version) != _version) return "invalid";
    var _read = painter_ReadRecord(_scope, _key, false, _client);
    if (_read.status != "ok" && _read.status != "missing") return _read.status;
    if (_read.status == "ok" && _read.version != _version) return "version_mismatch";
    return painter_CommitRecord(painter_RecordSlot(_scope, _key, _client), _version, _data);
}

function painter_RestoreRecord(_scope, _key, _client = "painter") {
    var _previous = painter_ReadRecord(_scope, _key, true, _client);
    if (_previous.status != "backup") return _previous.status;
    return painter_CommitRecord(painter_RecordSlot(_scope, _key, _client), _previous.version, _previous.data);
}

// The callback transforms one version at a time. Commit only after the entire chain succeeds.
function painter_MigrateRecord(_scope, _key, _target, _convert, _client = "painter") {
    var _row = painter_ReadRecord(_scope, _key, false, _client);
    if (_row.status != "ok") return _row.status;
    if (!is_real(_target) || _target != floor(_target) || _target < _row.version) return "version_mismatch";
    if (_row.version == _target) return "ok";
    var _next = _row.data;
    for (var _v = _row.version; _v < _target; _v++) {
        _next = _convert(_v, _next);
        if (!is_struct(_next)) return "migration_failed";
    }
    return painter_CommitRecord(painter_RecordSlot(_scope, _key, _client), _target, _next);
}
