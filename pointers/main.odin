package main
import "core:fmt"

main :: proc(){
    arr := [?]int{1,2,3,4,5}
    p := raw_data(arr[:])
    fmt.println(p)
}

