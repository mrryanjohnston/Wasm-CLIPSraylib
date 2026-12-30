; raylib [shaders] example - palette switch
;
; A port of examples/shaders/shaders_palette_switch.c from raylib. Eight
; grey bands are drawn, each with its own index as its colour, and the
; fragment shader replaces every index with that colour of the current
; palette. LEFT and RIGHT change the palette.
;
; Everything the rules decide on is a fact. The render rule draws a frame
; and asserts what the keyboard reported; the rule that matches those keys
; changes the palette and asserts the keys as handled, which is what the
; render rule matches. No two rules that match the same facts disagree, so
; the order in which rules fire makes no difference.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Marco Lizza, reviewed by Ramon Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - palette switch")
(raylib-set-target-fps 60)

(deffacts init
	; Load shader to be used on some parts drawing
	; NOTE: FALSE for the vertex shader is raylib's default vertex shader
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

const int MAX_INDEXED_COLORS = 8;

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// Input uniform values
uniform sampler2D texture0;
uniform ivec3 palette[MAX_INDEXED_COLORS];
//uniform sampler2D palette; // Alternative to ivec3, palette provided as a 256x1 texture

void main()
{
    // Texel color fetching from texture sampler
    vec4 texelColor = texture2D(texture0, fragTexCoord)*fragColor;

    // Convert the (normalized) texel color RED component (GB would work, too)
    // to the palette index by scaling up from [0..1] to [0..255]
    int index = int(texelColor.r*255.0);

    ivec3 color = ivec3(0);

    // NOTE: On GLSL 100 we are not allowed to index a uniform array by a variable value,
    // a constant must be used, so this logic...
    if (index == 0) color = palette[0];
    else if (index == 1) color = palette[1];
    else if (index == 2) color = palette[2];
    else if (index == 3) color = palette[3];
    else if (index == 4) color = palette[4];
    else if (index == 5) color = palette[5];
    else if (index == 6) color = palette[6];
    else if (index == 7) color = palette[7];

    //gl_FragColor = texture2D(palette, texelColor.xy); // Alternative to ivec3

    // Calculate final fragment color. Note that the palette color components
    // are defined in the range [0..255] and need to be normalized to [0..1]
    gl_FragColor = vec4(float(color.x)/255.0, float(color.y)/255.0, float(color.z)/255.0, texelColor.a);
}"))
	(colors-per-palette 8)
	; Each palette is its number, its name, and 8 colours of 3 values
	(palette 0 "3-BIT RGB"
		0 0 0
		255 0 0
		0 255 0
		0 0 255
		0 255 255
		255 0 255
		255 255 0
		255 255 255)
	(palette 1 "AMMO-8 (GameBoy-like)"
		4 12 6
		17 35 24
		30 58 41
		48 93 66
		77 128 97
		137 162 87
		190 220 127
		238 255 204)
	(palette 2 "RKBV (2-strip film)"
		21 25 26
		138 76 88
		217 98 117
		230 184 193
		69 107 115
		75 151 166
		165 189 194
		255 245 247)
	(last-palette 2)
	(current-palette 0)
	(window-should-close FALSE)
	; Whether KEY_LEFT and KEY_RIGHT were pressed
	(palette-keys FALSE FALSE))

; Get variable (uniform) location on the shader to connect with the program
(defrule find-shader-locations
	(shader $?shader)
	=>
	(assert (palette-loc (raylib-get-shader-location (expand$ ?shader) "palette"))))

(defrule next-palette
	?k <- (palette-keys FALSE TRUE)
	(last-palette ?last)
	?c <- (current-palette ?current&:(< ?current ?last))
	=>
	(retract ?k ?c)
	(assert
		(palette-keys FALSE FALSE)
		(current-palette (+ ?current 1))))

(defrule next-palette-after-last
	?k <- (palette-keys FALSE TRUE)
	(last-palette ?last)
	?c <- (current-palette ?last)
	=>
	(retract ?k ?c)
	(assert
		(palette-keys FALSE FALSE)
		(current-palette 0)))

(defrule previous-palette
	?k <- (palette-keys TRUE FALSE)
	?c <- (current-palette ?current&:(> ?current 0))
	=>
	(retract ?k ?c)
	(assert
		(palette-keys FALSE FALSE)
		(current-palette (- ?current 1))))

(defrule previous-palette-before-first
	?k <- (palette-keys TRUE FALSE)
	(last-palette ?last)
	?c <- (current-palette 0)
	=>
	(retract ?k ?c)
	(assert
		(palette-keys FALSE FALSE)
		(current-palette ?last)))

(defrule both-palette-keys
	?k <- (palette-keys TRUE TRUE)
	=>
	(retract ?k)
	(assert (palette-keys FALSE FALSE)))

(defrule render
	(shader $?shader)
	(palette-loc ?palette-loc)
	(colors-per-palette ?colors)
	(current-palette ?current)
	(palette ?current ?name $?values)
	?w <- (window-should-close FALSE)
	?k <- (palette-keys FALSE FALSE)
	=>
	(retract ?w ?k)
	(bind ?line-height (div (raylib-get-screen-height) ?colors))

	; Send palette data to the shader to be used on drawing
	; NOTE: We are sending 8 values of the type ivec3, in one multifield
	(raylib-set-shader-value-v (expand$ ?shader) ?palette-loc (create$ ?values) SHADER_UNIFORM_IVEC3 ?colors)

	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)

		(raylib-begin-shader-mode (expand$ ?shader))
			(loop-for-count (?band 0 (- ?colors 1))
				; Draw horizontal screen-wide rectangles with increasing "palette index"
				; The used palette index is encoded in the RGB components of the pixel
				(raylib-draw-rectangle 0 (* ?line-height ?band) (raylib-get-screen-width) ?line-height
					?band ?band ?band 255))
		(raylib-end-shader-mode)

		(raylib-draw-text "< >" 10 10 30 DARKBLUE)
		(raylib-draw-text "CURRENT PALETTE:" 60 15 20 RAYWHITE)
		(raylib-draw-text ?name 300 15 20 RED)

		(raylib-draw-fps 700 15)
	(raylib-end-drawing)
	(assert
		(window-should-close (raylib-window-should-close))
		(palette-keys (raylib-is-key-pressed KEY_LEFT) (raylib-is-key-pressed KEY_RIGHT))))

(defrule die
	(window-should-close TRUE)
	(shader $?shader)
	=>
	(raylib-unload-shader (expand$ ?shader))
	(raylib-close-window)
	(exit))

(reset)
(run)
