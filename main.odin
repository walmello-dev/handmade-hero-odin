package main

import win "core:sys/windows"

main :: proc(){
    instance := win.HINSTANCE(win.GetModuleHandleW(nil))
    win.MessageBoxW(nil, "hello, world", "titulo", 0)

    windowClass := win.WNDCLASSA {
        
    }

}