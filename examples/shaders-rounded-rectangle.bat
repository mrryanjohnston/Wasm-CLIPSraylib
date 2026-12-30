; raylib [shaders] example - rounded rectangle
;
; A port of examples/shaders/shaders_rounded_rectangle.c from raylib. One
; fragment shader draws a rectangle with a radius for each corner, a shadow
; and a border, and is drawn four times with different parts switched on.
;
; Everything the rules decide on is a fact: the rounded rectangle is a fact
; without shader locations until a rule finds them, and the render rule,
; which matches one that has them, draws a frame and asserts whether the
; window should close.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Anstro Pleuton, reviewed by Ramon
; Santamaria. Rounded rectangle SDF by Iñigo Quilez, MIT License.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - rounded rectangle")
(raylib-set-target-fps 60)

; Rounded rectangle data: what the C example keeps in a struct. The shader
; locations are nil until find-shader-locations fills them in
(deftemplate rounded-rectangle
	(multislot corner-radius)     ; top-left, top-right, bottom-left, bottom-right
	(slot shadow-radius)
	(multislot shadow-offset)
	(slot shadow-scale)
	(slot border-thickness)       ; inner-border thickness
	(slot rectangle-loc)
	(slot radius-loc)
	(slot color-loc)
	(slot shadow-radius-loc)
	(slot shadow-offset-loc)
	(slot shadow-scale-loc)
	(slot shadow-color-loc)
	(slot border-thickness-loc)
	(slot border-color-loc))

; A colour as the four floats in 0.0..1.0 a shader takes
(deffunction normalized (?r ?g ?b ?a)
	(create$ (/ ?r 255.0) (/ ?g 255.0) (/ ?b 255.0) (/ ?a 255.0)))

(deffacts init
	(shader (raylib-load-shader-from-memory "#version 100

// Input vertex attributes
attribute vec3 vertexPosition;
attribute vec2 vertexTexCoord;
attribute vec3 vertexNormal;
attribute vec4 vertexColor;

// Input uniform values
uniform mat4 mvp;

// Output vertex attributes (to fragment shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// NOTE: Add your custom variables here

void main()
{
    // Send vertex attributes to fragment shader
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor;

    // Calculate final vertex position
    gl_Position = mvp*vec4(vertexPosition, 1.0);
}" "#version 100

precision mediump float;

// NOTE: SDF by Iñigo Quilez, licensed under MIT License

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// Input uniform values
uniform sampler2D texture0;
uniform vec4 colDiffuse;

uniform vec4 rectangle; // Rectangle dimensions (x, y, width, height)
uniform vec4 radius; // Corner radius (top-left, top-right, bottom-left, bottom-right)
uniform vec4 color;

// Shadow parameters
uniform float shadowRadius;
uniform vec2 shadowOffset;
uniform float shadowScale;
uniform vec4 shadowColor;

// Border parameters
uniform float borderThickness;
uniform vec4 borderColor;

// Create a rounded rectangle using signed distance field
// Thanks to Iñigo Quilez (https://www.iquilezles.org/www/articles/distfunctions/distfunctions.htm)
// And thanks to inobelar (https://www.shadertoy.com/view/fsdyzB) for shader
// MIT License
float RoundedRectangleSDF(vec2 fragCoord, vec2 center, vec2 halfSize, vec4 radius)
{
    vec2 fragFromCenter = fragCoord - center;

    // Determine which corner radius to use
    radius.xy = (fragFromCenter.y > 0.0) ? radius.xy : radius.zw;
    radius.x  = (fragFromCenter.x < 0.0) ? radius.x  : radius.y;

    // Calculate signed distance field
    vec2 dist = abs(fragFromCenter) - halfSize + radius.x;
    return min(max(dist.x, dist.y), 0.0) + length(max(dist, 0.0)) - radius.x;
}

void main()
{
    // Texel color fetching from texture sampler
    vec4 texelColor = texture2D(texture0, fragTexCoord);

    // Requires fragment coordinate varying pixels
    vec2 fragCoord = gl_FragCoord.xy;

    // Calculate signed distance field for rounded rectangle
    vec2 halfSize = rectangle.zw*0.5;
    vec2 center = rectangle.xy + halfSize;
    float recSDF = RoundedRectangleSDF(fragCoord, center, halfSize, radius);

    // Calculate signed distance field for rectangle shadow
    vec2 shadowHalfSize = halfSize*shadowScale;
    vec2 shadowCenter = center + shadowOffset;
    float shadowSDF = RoundedRectangleSDF(fragCoord, shadowCenter, shadowHalfSize, radius);

    // Caculate alpha factors
    float recFactor = smoothstep(1.0, 0.0, recSDF);
    float shadowFactor = smoothstep(shadowRadius, 0.0, shadowSDF);
    float borderFactor = smoothstep(0.0, 1.0, recSDF + borderThickness)*recFactor;

    // Multiply each color by its respective alpha factor
    vec4 recColor = vec4(color.rgb, color.a*recFactor);
    vec4 shadowCol = vec4(shadowColor.rgb, shadowColor.a*shadowFactor);
    vec4 borderCol = vec4(borderColor.rgb, borderColor.a*borderFactor);

    // Combine the colors varying the order (shadow, rectangle, border)
    gl_FragColor = mix(mix(shadowCol, recColor, recColor.a), borderCol, borderCol.a);
}"))
	(rounded-rectangle
		(corner-radius 5.0 10.0 15.0 20.0)
		(shadow-radius 20.0)
		(shadow-offset 0.0 -5.0)
		(shadow-scale 0.95)
		(border-thickness 5.0))
	(rectangle-color (normalized 0 121 241 255))   ; BLUE
	(shadow-color (normalized 0 82 172 255))       ; DARKBLUE
	(border-color (normalized 102 191 255 255))    ; SKYBLUE
	(no-color 0.0 0.0 0.0 0.0)
	(window-should-close FALSE))

(deffunction loc (?shader ?name)
	(raylib-get-shader-location (expand$ ?shader) ?name))

(deffunction set-vec4 (?shader ?location $?value)
	(raylib-set-shader-value (expand$ ?shader) ?location ?value SHADER_UNIFORM_VEC4))

; Update rounded rectangle uniforms
(deffunction update-rounded-rectangle (?shader ?rec)
	(raylib-set-shader-value (expand$ ?shader) (fact-slot-value ?rec radius-loc)
		(fact-slot-value ?rec corner-radius) SHADER_UNIFORM_VEC4)
	(raylib-set-shader-value (expand$ ?shader) (fact-slot-value ?rec shadow-radius-loc)
		(fact-slot-value ?rec shadow-radius) SHADER_UNIFORM_FLOAT)
	(raylib-set-shader-value (expand$ ?shader) (fact-slot-value ?rec shadow-offset-loc)
		(fact-slot-value ?rec shadow-offset) SHADER_UNIFORM_VEC2)
	(raylib-set-shader-value (expand$ ?shader) (fact-slot-value ?rec shadow-scale-loc)
		(fact-slot-value ?rec shadow-scale) SHADER_UNIFORM_FLOAT)
	(raylib-set-shader-value (expand$ ?shader) (fact-slot-value ?rec border-thickness-loc)
		(fact-slot-value ?rec border-thickness) SHADER_UNIFORM_FLOAT))

; The frame around a rectangle and its label, then the rectangle itself, a
; full-screen quad the shader cuts down to ?x ?y ?width ?height. Each of the
; three colours is four floats; all zeros leaves that part out.
(deffunction draw-rounded-rectangle (?shader ?rec ?label ?margin ?x ?y ?width ?height
                                     ?color ?shadow-color ?border-color)
	(raylib-draw-rectangle-lines (- ?x ?margin) (- ?y ?margin)
		(+ ?width (* 2 ?margin)) (+ ?height (* 2 ?margin)) DARKGRAY)
	(raylib-draw-text ?label (- ?x ?margin) (- ?y ?margin 15) 10 DARKGRAY)

	; Flip Y axis to match shader coordinate system
	(set-vec4 ?shader (fact-slot-value ?rec rectangle-loc)
		?x (- (raylib-get-screen-height) ?y ?height) ?width ?height)
	(set-vec4 ?shader (fact-slot-value ?rec color-loc) ?color)
	(set-vec4 ?shader (fact-slot-value ?rec shadow-color-loc) ?shadow-color)
	(set-vec4 ?shader (fact-slot-value ?rec border-color-loc) ?border-color)

	(raylib-begin-shader-mode (expand$ ?shader))
		(raylib-draw-rectangle 0 0 (raylib-get-screen-width) (raylib-get-screen-height) WHITE)
	(raylib-end-shader-mode))

; Set the rounded rectangle's uniform locations, and its uniforms
(defrule find-shader-locations
	(shader $?shader)
	?rec <- (rounded-rectangle (rectangle-loc nil))
	=>
	(update-rounded-rectangle ?shader (modify ?rec
		(rectangle-loc (loc ?shader "rectangle"))
		(radius-loc (loc ?shader "radius"))
		(color-loc (loc ?shader "color"))
		(shadow-radius-loc (loc ?shader "shadowRadius"))
		(shadow-offset-loc (loc ?shader "shadowOffset"))
		(shadow-scale-loc (loc ?shader "shadowScale"))
		(shadow-color-loc (loc ?shader "shadowColor"))
		(border-thickness-loc (loc ?shader "borderThickness"))
		(border-color-loc (loc ?shader "borderColor")))))

(defrule render
	(shader $?shader)
	?rec <- (rounded-rectangle (rectangle-loc ~nil))
	(rectangle-color $?rectangle-color)
	(shadow-color $?shadow-color)
	(border-color $?border-color)
	(no-color $?none)
	?w <- (window-should-close FALSE)
	=>
	(retract ?w)
	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)

		; Draw rectangle box with rounded corners using shader
		(draw-rounded-rectangle ?shader ?rec "Rounded rectangle" 20 50 70 110 60
			?rectangle-color ?none ?none)

		; Draw rectangle shadow using shader
		(draw-rounded-rectangle ?shader ?rec "Rounded rectangle shadow" 20 50 200 110 60
			?none ?shadow-color ?none)

		; Draw rectangle's border using shader
		(draw-rounded-rectangle ?shader ?rec "Rounded rectangle border" 20 50 330 110 60
			?none ?none ?border-color)

		; Draw one more rectangle with all three colors
		(draw-rounded-rectangle ?shader ?rec "Rectangle with all three combined" 30 240 80 500 300
			?rectangle-color ?shadow-color ?border-color)

		(raylib-draw-text "(c) Rounded rectangle SDF by Iñigo Quilez. MIT License."
			(- (raylib-get-screen-width) 300) (- (raylib-get-screen-height) 20) 10 BLACK)
	(raylib-end-drawing)
	(assert (window-should-close (raylib-window-should-close))))

(defrule die
	(window-should-close TRUE)
	(shader $?shader)
	=>
	(raylib-unload-shader (expand$ ?shader))
	(raylib-close-window)
	(exit))

(reset)
(run)
