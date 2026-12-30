; raylib [shaders] example - texture outline
;
; A port of examples/shaders/shaders_texture_outline.c from raylib. The
; fragment shader draws an outline around the opaque part of a texture; the
; mouse wheel changes its size.
;
; Everything the rules decide on is a fact. The render rule draws a frame
; and asserts how far the mouse wheel moved; the rule that matches that
; movement changes the outline and asserts the movement as none, which is
; what the render rule matches. No two rules that match the same facts
; disagree, so the order in which rules fire makes no difference.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Serenity Skiff (@GoldenThumbs), reviewed by
; Ramon Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - texture outline")
(raylib-set-target-fps 60)

(deffacts init
	(texture (raylib-load-texture "fudesumi.png"))
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// Input uniform values
uniform sampler2D texture0;
uniform vec4 colDiffuse;

uniform vec2 textureSize;
uniform float outlineSize;
uniform vec4 outlineColor;

void main()
{
    vec4 texel = texture2D(texture0, fragTexCoord);   // Get texel color
    vec2 texelScale = vec2(0.0);
    texelScale.x = outlineSize/textureSize.x;
    texelScale.y = outlineSize/textureSize.y;

    // We sample four corner texels, but only for the alpha channel (this is for the outline)
    vec4 corners = vec4(0.0);
    corners.x = texture2D(texture0, fragTexCoord + vec2(texelScale.x, texelScale.y)).a;
    corners.y = texture2D(texture0, fragTexCoord + vec2(texelScale.x, -texelScale.y)).a;
    corners.z = texture2D(texture0, fragTexCoord + vec2(-texelScale.x, texelScale.y)).a;
    corners.w = texture2D(texture0, fragTexCoord + vec2(-texelScale.x, -texelScale.y)).a;

    float outline = min(dot(corners, vec4(1.0)), 1.0);
    vec4 color = mix(vec4(0.0), outlineColor, outline);
    gl_FragColor = mix(color, texel, texel.a);
}"))
	(outline-size 2.0)
	(smallest-outline-size 1.0)
	(outline-color 1.0 0.0 0.0 1.0)   ; Normalized RED color
	(window-should-close FALSE)
	(mouse-wheel-move 0.0))

; Get shader locations, and set the shader values that never change
(defrule find-shader-locations
	(shader $?shader)
	; A texture is id, width, height, mipmaps, format
	(texture ? ?width ?height ? ?)
	(outline-color $?outline-color)
	=>
	(assert (outline-size-loc (raylib-get-shader-location (expand$ ?shader) "outlineSize")))
	(raylib-set-shader-value (expand$ ?shader) (raylib-get-shader-location (expand$ ?shader) "outlineColor")
		(create$ ?outline-color) SHADER_UNIFORM_VEC4)
	(raylib-set-shader-value (expand$ ?shader) (raylib-get-shader-location (expand$ ?shader) "textureSize")
		(create$ ?width ?height) SHADER_UNIFORM_VEC2))

(defrule change-outline-size
	?m <- (mouse-wheel-move ?move&:(<> ?move 0))
	(smallest-outline-size ?smallest)
	?o <- (outline-size ?size&:(>= (+ ?size ?move) ?smallest))
	=>
	(retract ?m ?o)
	(assert
		(mouse-wheel-move 0.0)
		(outline-size (+ ?size ?move))))

(defrule outline-size-is-smallest
	?m <- (mouse-wheel-move ?move&:(<> ?move 0))
	(smallest-outline-size ?smallest)
	?o <- (outline-size ?size&:(< (+ ?size ?move) ?smallest))
	=>
	(retract ?m ?o)
	(assert
		(mouse-wheel-move 0.0)
		(outline-size ?smallest)))

(defrule render
	(texture $?texture)
	(shader $?shader)
	(outline-size-loc ?outline-size-loc)
	(outline-size ?size)
	?w <- (window-should-close FALSE)
	?m <- (mouse-wheel-move ?move&:(= ?move 0))
	=>
	(retract ?w ?m)
	(raylib-set-shader-value (expand$ ?shader) ?outline-size-loc ?size SHADER_UNIFORM_FLOAT)

	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)

		(raylib-begin-shader-mode (expand$ ?shader))
			(raylib-draw-texture (expand$ ?texture)
				(- (div (raylib-get-screen-width) 2) (div (nth$ 2 ?texture) 2)) -30 WHITE)
		(raylib-end-shader-mode)

		(raylib-draw-text "Shader-based
texture
outline" 10 10 20 GRAY)
		(raylib-draw-text "Scroll mouse wheel to
change outline size" 10 72 20 GRAY)
		(raylib-draw-text (format nil "Outline size: %d px" (integer ?size)) 10 120 20 MAROON)

		(raylib-draw-fps 710 10)
	(raylib-end-drawing)
	(assert
		(window-should-close (raylib-window-should-close))
		(mouse-wheel-move (raylib-get-mouse-wheel-move))))

(defrule die
	(window-should-close TRUE)
	(texture $?texture)
	(shader $?shader)
	=>
	(raylib-unload-texture (expand$ ?texture))
	(raylib-unload-shader (expand$ ?shader))
	(raylib-close-window)
	(exit))

(reset)
(run)
