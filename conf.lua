function love.conf(t)
    t.title = "SudoQu"
    t.version = "11.5"

    t.window.width = 450
    t.window.height = 800
    t.window.resizable = true
    t.window.highdpi = true
    t.window.minwidth = 320
    t.window.minheight = 480

    t.modules.joystick = false
    t.modules.physics = false
end
