package main

import "core:mem"
import "base:runtime"
import "core:fmt"
import win "core:sys/windows"

running : bool
bitmap_handle : win.HBITMAP
bitmap_memory : win.LPVOID
bitmap_memory_size : win.SIZE_T
bitmap_width : i32
bitmap_height : i32
bitmap_info : win.BITMAPINFO
bytes_per_pixel : i32 = 4
offsetX, offsetY : i32

client_rect : win.RECT

draw_weird_gradient :: proc(offsetX, offsetY : i32){
    pitch := bitmap_width * bytes_per_pixel
    row := cast([^]u8)bitmap_memory

    for y in 0..<bitmap_height {
        pixel := cast([^]u32)row
        for x in 0..<bitmap_width {
            green := x + offsetX
            blue := y + offsetY
            pixel[0] = cast(u32)(green << 8| blue)
            pixel = mem.ptr_offset(pixel, 1)
        }
        row = mem.ptr_offset(row, pitch)
    }
}

resize_dib_section :: proc(width: i32, height: i32){
    if(bitmap_memory != nil){
        win.VirtualFree(bitmap_memory, bitmap_memory_size , win.MEM_RELEASE)
    }

    bitmap_info.bmiHeader = {
        biSize = size_of(bitmap_info.bmiHeader),
        biWidth = width,
        biHeight = -height,
        biPlanes = 1,
        biBitCount = 32,
        biCompression = win.BI_RGB
    }

    bitmap_width = width
    bitmap_height = height

    bitmap_memory_size = win.SIZE_T((width * height) * bytes_per_pixel)
    bitmap_memory = win.VirtualAlloc(nil, win.SIZE_T(bitmap_memory_size), win.MEM_RESERVE | win.MEM_COMMIT, win.PAGE_READWRITE)
    draw_weird_gradient(offsetX , offsetY)
}

update_window :: proc(device_context: win.HDC, client_rect: win.RECT){
    client_width  := client_rect.right - client_rect.left
    client_height := client_rect.bottom - client_rect.top

    win.StretchDIBits(
        device_context,
        0, 0, client_width, client_height,
        0, 0, bitmap_width, bitmap_height,
        bitmap_memory,
        &bitmap_info,
        win.DIB_RGB_COLORS,
        win.SRCCOPY,        
    )
}

win_proc :: proc "stdcall" (hwnd: win.HWND,msg:  win.UINT,w_param: win.WPARAM,l_param: win.LPARAM) -> win.LRESULT {
    context = runtime.default_context()

    switch msg {
        case win.WM_CLOSE:
            running = false
            return 0
        case win.WM_SIZE:
            client_rect : win.RECT
            bitmap_info : win.BITMAPINFO
            win.GetClientRect(hwnd, &client_rect)

            width := client_rect.right - client_rect.left
            height := client_rect.bottom - client_rect.top

            resize_dib_section(width, height);
            return 0;
        case win.WM_PAINT:
            paint : win.PAINTSTRUCT
            device_context := win.BeginPaint(hwnd, &paint)
            win.GetClientRect(hwnd, &client_rect)
            update_window(device_context, client_rect)
            win.EndPaint(hwnd, &paint)
            return 0;
    }
    return win.DefWindowProcW(hwnd , msg, w_param, l_param)
}

main :: proc(){
    instance := win.HINSTANCE(win.GetModuleHandleW(nil))

    windowClass := win.WNDCLASSW {
        style = win.CS_HREDRAW | win.CS_VREDRAW | win.CS_OWNDC,
        lpfnWndProc = win_proc,
        hInstance = instance,
        lpszClassName = "HandmadeHeroWindowClass"
    }


    if(win.RegisterClassW(&windowClass) != 0){
        window_handle := win.CreateWindowExW(
            0, 
            windowClass.lpszClassName,
            "Handmade Hero",
            win.WS_OVERLAPPEDWINDOW | win.WS_VISIBLE,
            win.CW_USEDEFAULT,
            win.CW_USEDEFAULT,
            win.CW_USEDEFAULT,
            win.CW_USEDEFAULT,
            nil,nil,
            instance,
            nil
        )
        if(window_handle != nil){
            Message : win.MSG
            running = true
            for running {
                offsetX += 1
                offsetY += 1
                if(win.PeekMessageW(&Message, nil, 0, 0, win.PM_REMOVE)){
                    win.TranslateMessage(&Message)
                    win.DispatchMessageW(&Message)
                }
                draw_weird_gradient(offsetX, offsetY)
                device_context := win.GetDC(window_handle)
                client_rect : win.RECT
                win.GetClientRect(window_handle, &client_rect)
                update_window(device_context, client_rect)
            }
        }
    }
}