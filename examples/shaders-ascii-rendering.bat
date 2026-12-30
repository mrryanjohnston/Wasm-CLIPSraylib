; raylib [shaders] example - ascii rendering
;
; A port of examples/shaders/shaders_ascii_rendering.c from raylib. The
; scene is drawn into a render texture, and the fragment shader redraws it
; out of characters. LEFT and RIGHT change the size of the characters.
;
; Everything the rules decide on is a fact. The render rule draws a frame
; and asserts what the keyboard reported; the rule that matches those keys
; changes the size and asserts the keys as handled, which is what the
; render rule matches. No two rules that match the same facts disagree, so
; the order in which rules fire makes no difference.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Maicon Santana (@maiconpintoabreu), reviewed
; by Ramon Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - ascii rendering")
(raylib-set-target-fps 60)

(deffacts init
	; Texture to test static drawing
	(fudesumi (raylib-load-texture "fudesumi.png"))
	; Texture to test moving drawing
	(raysan (raylib-load-texture "raysan.png"))
	; Load shader to be used on postprocessing
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

// Input from the vertex shader
varying vec2 fragTexCoord;

// Output color for the screen
varying vec4 finalColor;

uniform sampler2D texture0;
uniform vec2 resolution;

// Fontsize less then 9 may be not complete
uniform float fontSize;

float GreyScale(in vec3 col)
{
    return dot(col, vec3(0.2126, 0.7152, 0.0722));
}

float GetCharacter(float n, vec2 p)
{
    p = floor(p*vec2(-4.0, 4.0) + 2.5);

    // Check if the calculated coordinate is inside the 5x5 grid (from 0.0 to 4.0)
    if (clamp(p.x, 0.0, 4.0) == p.x && clamp(p.y, 0.0, 4.0) == p.y)
    {
        float a = floor(p.x + 0.5) + 5.0*floor(p.y + 0.5);

        // This checked if the 'a'-th bit of 'n' was set
        float shiftedN = floor(n/pow(2.0, a));

        if (mod(shiftedN, 2.0) == 1.0)
        {
            return 1.0; // The bit is on
        }
    }

    return 0.0; // The bit is off, or we are outside the grid
}

// -----------------------------------------------------------------------------
// Main shader logic
// -----------------------------------------------------------------------------

void main()
{
    vec2 charPixelSize = vec2(fontSize, fontSize);
    vec2 uvCellSize = charPixelSize/resolution;

    // The cell size is based on the fontSize set by application
    vec2 cellUV = floor(fragTexCoord/uvCellSize)*uvCellSize;

    vec3 cellColor = texture2D(texture0, cellUV).rgb;

    // Gray is used to define what character will be selected to draw
    float gray = GreyScale(cellColor);

	float n =  4096.0;

    // Character set from https://www.shadertoy.com/view/lssGDj
    // Create new bitmaps https://thrill-project.com/archiv/coding/bitmap/
    if (gray > 0.2) n = 65600.0;    // :
	if (gray > 0.3) n = 18725316.0; // v
	if (gray > 0.4) n = 15255086.0; // o
	if (gray > 0.5) n = 13121101.0; // &
	if (gray > 0.6) n = 15252014.0; // 8
	if (gray > 0.7) n = 13195790.0; // @
	if (gray > 0.8) n = 11512810.0; // #

    vec2 localUV = (fragTexCoord - cellUV)/uvCellSize; // Range [0.0, 1.0]

    vec2 p = localUV*2.0 - 1.0; // Range [-1.0, 1.0]

    // cellColor and charShape will define the color of the char
    vec3 color = cellColor*GetCharacter(n, p);

    gl_FragColor = vec4(color, 1.0);
}"))
	; RenderTexture to apply the postprocessing later
	(target (raylib-load-render-texture 800 450))
	; The character size for the ASCII effect, and the least and most it can be
	(font-size 9.0)
	(smallest-font-size 9.0)
	(largest-font-size 15.0)
	; The moving texture goes from one x to the other and back
	(circle-position 40.0 225.0)
	(circle-speed 1.0)
	(circle-range 40.0 200.0)
	(window-should-close FALSE)
	; Whether KEY_LEFT and KEY_RIGHT were pressed
	(font-size-keys FALSE FALSE))

; These locations are used to send data to the GPU
(defrule find-shader-locations
	(shader $?shader)
	=>
	(assert (font-size-loc (raylib-get-shader-location (expand$ ?shader) "fontSize")))
	(raylib-set-shader-value (expand$ ?shader) (raylib-get-shader-location (expand$ ?shader) "resolution")
		(create$ (raylib-get-screen-width) (raylib-get-screen-height)) SHADER_UNIFORM_VEC2))

(defrule reduce-font-size
	?k <- (font-size-keys TRUE FALSE)
	(smallest-font-size ?smallest)
	?f <- (font-size ?size&:(> ?size ?smallest))
	=>
	(retract ?k ?f)
	(assert
		(font-size-keys FALSE FALSE)
		(font-size (- ?size 1))))

(defrule cannot-reduce-font-size
	?k <- (font-size-keys TRUE FALSE)
	(smallest-font-size ?smallest)
	(font-size ?size&:(<= ?size ?smallest))
	=>
	(retract ?k)
	(assert (font-size-keys FALSE FALSE)))

(defrule increase-font-size
	?k <- (font-size-keys FALSE TRUE)
	(largest-font-size ?largest)
	?f <- (font-size ?size&:(< ?size ?largest))
	=>
	(retract ?k ?f)
	(assert
		(font-size-keys FALSE FALSE)
		(font-size (+ ?size 1))))

(defrule cannot-increase-font-size
	?k <- (font-size-keys FALSE TRUE)
	(largest-font-size ?largest)
	(font-size ?size&:(>= ?size ?largest))
	=>
	(retract ?k)
	(assert (font-size-keys FALSE FALSE)))

(defrule both-font-size-keys
	?k <- (font-size-keys TRUE TRUE)
	=>
	(retract ?k)
	(assert (font-size-keys FALSE FALSE)))

; The texture turns round when it has gone past either end of its range
(defrule revert-circle-speed
	(circle-position ?x ?)
	(circle-range ?least ?most)
	?s <- (circle-speed ?speed)
	(test (or
		(and (> ?speed 0) (> ?x ?most))
		(and (< ?speed 0) (< ?x ?least))))
	=>
	(retract ?s)
	(assert (circle-speed (* -1 ?speed))))

(defrule render
	(fudesumi $?fudesumi)
	(raysan $?raysan)
	(shader $?shader)
	(font-size-loc ?font-size-loc)
	(target $?target)
	(font-size ?size)
	?c <- (circle-position ?x ?y)
	(circle-range ?least ?most)
	(circle-speed ?speed)
	?w <- (window-should-close FALSE)
	?k <- (font-size-keys FALSE FALSE)
	(test (or
		(and (> ?speed 0) (<= ?x ?most))
		(and (< ?speed 0) (>= ?x ?least))))
	=>
	(retract ?c ?w ?k)

	; Set fontsize for the shader
	(raylib-set-shader-value (expand$ ?shader) ?font-size-loc ?size SHADER_UNIFORM_FLOAT)

	; Draw the scene in a render texture
	(raylib-begin-texture-mode (expand$ ?target))
		(raylib-clear-background WHITE)
		(raylib-draw-texture (expand$ ?fudesumi) 500 -30 WHITE)
		(raylib-draw-texture-v (expand$ ?raysan) ?x ?y WHITE)
	(raylib-end-texture-mode)

	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)

		(raylib-begin-shader-mode (expand$ ?shader))
			; Draw the scene texture (that we rendered earlier) to the screen
			; The shader will process every pixel of this texture
			; A render texture is stored upside down, hence the negative height
			(raylib-draw-texture-rec (expand$ (subseq$ ?target 2 6))
				0 0 (nth$ 3 ?target) (* -1 (nth$ 4 ?target)) 0 0 WHITE)
		(raylib-end-shader-mode)

		(raylib-draw-rectangle 0 0 (raylib-get-screen-width) 40 BLACK)
		(raylib-draw-text (format nil "Ascii effect - FontSize:%2.0f - [Left] -1 [Right] +1 " ?size)
			120 10 20 LIGHTGRAY)
		(raylib-draw-fps 10 10)
	(raylib-end-drawing)
	(assert
		(circle-position (+ ?x ?speed) ?y)
		(window-should-close (raylib-window-should-close))
		(font-size-keys (raylib-is-key-pressed KEY_LEFT) (raylib-is-key-pressed KEY_RIGHT))))

(defrule die
	(window-should-close TRUE)
	(fudesumi $?fudesumi)
	(raysan $?raysan)
	(shader $?shader)
	(target $?target)
	=>
	(raylib-unload-render-texture (expand$ ?target))
	(raylib-unload-shader (expand$ ?shader))
	(raylib-unload-texture (expand$ ?fudesumi))
	(raylib-unload-texture (expand$ ?raysan))
	(raylib-close-window)
	(exit))

(reset)
(run)
