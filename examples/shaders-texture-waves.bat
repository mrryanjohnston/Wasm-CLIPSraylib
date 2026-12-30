; raylib [shaders] example - texture waves
;
; A port of examples/shaders/shaders_texture_waves.c from raylib. The
; fragment shader bends a texture into waves that move with the "seconds"
; uniform, which is set every frame.
;
; Everything the rules decide on is a fact: the render rule draws a frame
; and asserts the seconds so far and whether the window should close, which
; either it or the die rule matches.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Anata (@anatagawa), reviewed by Ramon
; Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - texture waves")
(raylib-set-target-fps 60)

(deffacts init
	; Load texture to apply shaders
	(texture (raylib-load-texture "space.png"))
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// Input uniform values
uniform sampler2D texture0;
uniform vec4 colDiffuse;

uniform float seconds;
uniform vec2 size;
uniform float freqX;
uniform float freqY;
uniform float ampX;
uniform float ampY;
uniform float speedX;
uniform float speedY;

void main()
{
    float pixelWidth = 1.0/size.x;
    float pixelHeight = 1.0/size.y;
    float aspect = pixelHeight/pixelWidth;
    float boxLeft = 0.0;
    float boxTop = 0.0;

    vec2 p = fragTexCoord;
    p.x += cos((fragTexCoord.y - boxTop)*freqX/(pixelWidth*750.0) + (seconds*speedX))*ampX*pixelWidth;
    p.y += sin((fragTexCoord.x - boxLeft)*freqY*aspect/(pixelHeight*750.0) + (seconds*speedY))*ampY*pixelHeight;

    gl_FragColor = texture2D(texture0, p)*colDiffuse*fragColor;
}"))
	; The shader's uniforms of one float, and their values
	(wave "freqX" 25.0)
	(wave "freqY" 25.0)
	(wave "ampX" 5.0)
	(wave "ampY" 5.0)
	(wave "speedX" 8.0)
	(wave "speedY" 8.0)
	(seconds 0.0)
	(window-should-close FALSE))

(defrule find-shader-locations
	(shader $?shader)
	=>
	(assert (seconds-loc (raylib-get-shader-location (expand$ ?shader) "seconds")))
	(raylib-set-shader-value (expand$ ?shader) (raylib-get-shader-location (expand$ ?shader) "size")
		(create$ (raylib-get-screen-width) (raylib-get-screen-height)) SHADER_UNIFORM_VEC2))

; Each wave fact is sent to the shader, and is then a fact that it was
(defrule set-wave
	(shader $?shader)
	?v <- (wave ?name ?value)
	=>
	(retract ?v)
	(raylib-set-shader-value (expand$ ?shader) (raylib-get-shader-location (expand$ ?shader) ?name)
		?value SHADER_UNIFORM_FLOAT)
	(assert (wave-set ?name ?value)))

(defrule render
	(texture $?texture)
	(shader $?shader)
	(seconds-loc ?seconds-loc)
	(not (wave ? ?))
	?s <- (seconds ?seconds)
	?w <- (window-should-close FALSE)
	=>
	(retract ?s ?w)
	(bind ?seconds (+ ?seconds (raylib-get-frame-time)))
	(raylib-set-shader-value (expand$ ?shader) ?seconds-loc ?seconds SHADER_UNIFORM_FLOAT)

	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)

		(raylib-begin-shader-mode (expand$ ?shader))
			(raylib-draw-texture (expand$ ?texture) 0 0 WHITE)
			(raylib-draw-texture (expand$ ?texture) (nth$ 2 ?texture) 0 WHITE)
		(raylib-end-shader-mode)
	(raylib-end-drawing)
	(assert
		(seconds ?seconds)
		(window-should-close (raylib-window-should-close))))

(defrule die
	(window-should-close TRUE)
	(texture $?texture)
	(shader $?shader)
	=>
	(raylib-unload-shader (expand$ ?shader))
	(raylib-unload-texture (expand$ ?texture))
	(raylib-close-window)
	(exit))

(reset)
(run)
