import {readFileSync} from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import fengari from 'fengari';
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=fengari;
export const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
export const addon=path.join(root,'addon','SalonAddon');
export const files=readFileSync(path.join(addon,'SalonAddon.toc'),'utf8').split(/\r?\n/).filter(x=>x.endsWith('.lua'));
export function runtime({full=false,source=''}={}) {
  const state=lauxlib.luaL_newstate(); lualib.luaL_openlibs(state);
  function run(code,name='test') {
    if(lauxlib.luaL_loadbuffer(state,to_luastring(code),null,to_luastring(name))!==lua.LUA_OK ||
        lua.lua_pcall(state,0,0,0)!==lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state,-1)));
  }
  run('S={}; unpack=table.unpack or unpack');
  if(full) run(readFileSync(path.join(root,'tests','wow.lua'),'utf8'),'wow.lua');
  if(source) run(source);
  for(const name of full?files:['Model.lua','Owners.lua','Wire.lua','Client.lua','Access.lua','Guild.lua','Workshop.lua','Enchantments.lua']) {
    const code=readFileSync(path.join(addon,name),'utf8');
    if(lauxlib.luaL_loadbuffer(state,to_luastring(code),null,to_luastring(name))!==lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state,-1)));
    lua.lua_pushstring(state,to_luastring('SalonAddon'));lua.lua_getglobal(state,to_luastring('S'));
    if(lua.lua_pcall(state,2,0,0)!==lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state,-1)));
  }
  return {run,close:()=>lua.lua_close(state)};
}
