; raylib [shaders] example - julia set
;
; A port of examples/shaders/shaders_julia_set.c from raylib. The fragment
; shader draws the Julia set of the constant c, which drifts over time; the
; mouse buttons zoom and move, and the keys pick a c, change the speed or
; reset the view.
;
; Everything the rules decide on is a fact. A render rule draws a frame and
; asserts what the keyboard and mouse reported, a fact for each group of
; keys that changes the same thing; the rule that matches a group makes the
; change and asserts the group as handled, which is what the render rules
; match. No two rules that match the same facts disagree, so the order in
; which rules fire makes no difference.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by Josh Colclough, reviewed by Ramon Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - julia set")
(raylib-set-target-fps 60)

(deffacts init
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

uniform vec2 c;                 // c.x = real, c.y = imaginary component. Equation done is z^2 + c
uniform vec2 offset;            // Offset of the scale
uniform float zoom;             // Zoom of the scale

// NOTE: Maximum number of shader for-loop iterations depend on GPU,
// for example, on RasperryPi for this examply only supports up to 60
const int maxIterations = 255;  // Max iterations to do.
const float colorCycles = 1.0;  // Number of times the color palette repeats.

// Square a complex number
vec2 ComplexSquare(vec2 z)
{
    return vec2(z.x*z.x - z.y*z.y, z.x*z.y*2.0);
}

// Convert Hue Saturation Value (HSV) color into RGB
vec3 Hsv2rgb(vec3 c)
{
    vec4 K = vec4(1.0, 2.0/3.0, 1.0/3.0, 3.0);
    vec3 p = abs(fract(c.xxx + K.xyz)*6.0 - K.www);
    return c.z*mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void main()
{
    /**********************************************************************************************
      Julia sets use a function z^2 + c, where c is a constant
      This function is iterated until the nature of the point is determined

      If the magnitude of the number becomes greater than 2, then from that point onward
      the number will get bigger and bigger, and will never get smaller (tends towards infinity)
      2^2 = 4, 4^2 = 8 and so on
      So at 2 we stop iterating

      If the number is below 2, we keep iterating
      But when do we stop iterating if the number is always below 2 (it converges)?
      That is what maxIterations is for
      Then we can divide the iterations by the maxIterations value to get a normalized value
      that we can then map to a color

      We use dot product (z.x*z.x + z.y*z.y) to determine the magnitude (length) squared
      And once the magnitude squared is > 4, then magnitude > 2 is also true (saves computational power)
    *************************************************************************************************/

    // The pixel coordinates are scaled so they are on the mandelbrot scale
    // NOTE: fragTexCoord already comes as normalized screen coordinates but offset must be normalized before scaling and zoom
    vec2 z = vec2((fragTexCoord.x - 0.5)*2.5, (fragTexCoord.y - 0.5)*1.5)/zoom;
    z.x += offset.x;
    z.y += offset.y;

    int iter = 0;
    for (int iterations = 0; iterations < maxIterations; iterations++)
    {
        z = ComplexSquare(z) + c;  // Iterate function
        if (dot(z, z) > 4.0) break;

        iter = iterations;
    }

    // Another few iterations decreases errors in the smoothing calculation
    // See http://linas.org/art-gallery/escape/escape.html for more information
    z = ComplexSquare(z) + c;
    z = ComplexSquare(z) + c;

    // This last part smooths the color (again see link above)
    float smoothVal = float(iter) + 1.0 - (log(log(length(z)))/log(2.0));

    // Normalize the value so it is between 0 and 1
    float norm = smoothVal/float(maxIterations);

    // If in set, color black. 0.999 allows for some float accuracy error
    if (norm > 0.999) gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
    else gl_FragColor = vec4(Hsv2rgb(vec3(norm*colorCycles, 1.0, 1.0)), 1.0);
}"))
	; A render texture for the shader to draw on
	(target (raylib-load-render-texture (raylib-get-screen-width) (raylib-get-screen-height)))

	; A few good julia sets: the key that picks each, counted from 1, and its c
	(point-of-interest 1 -0.348827 0.607167)
	(point-of-interest 2 -0.786268 0.169728)
	(point-of-interest 3 -0.8 0.156)
	(point-of-interest 4 0.285 0.0)
	(point-of-interest 5 -0.835 -0.2321)
	(point-of-interest 6 -0.70176 -0.3842)

	(zoom-speed 1.01)
	(offset-speed-mul 2.0)
	(starting-zoom 0.75)

	(c -0.348827 0.607167)
	(offset 0.0 0.0)
	(zoom 0.75)
	(increment-speed 0)      ; Multiplier of speed to change c value
	(show-controls TRUE)

	(window-should-close FALSE)
	(mouse-position 0.0 0.0)
	(frame-time 0.0)
	; Whether each of the keys 1 to 6 was pressed
	(point-keys FALSE FALSE FALSE FALSE FALSE FALSE)
	; Whether KEY_R was pressed, and the left and right mouse buttons are down
	(view-keys FALSE FALSE FALSE)
	; Whether KEY_SPACE, KEY_LEFT and KEY_RIGHT were pressed
	(speed-keys FALSE FALSE FALSE)
	; Whether KEY_F1 was pressed
	(controls-key FALSE))

; The camera moves at a velocity that is the distance of the mouse from the
; center of the screen, with a magnitude that depends on the zoom
(deffunction move-offset (?offset ?mouse ?screen-size ?offset-speed-mul ?zoom ?frame-time)
	(+ ?offset (* ?frame-time (/ (* (- (/ ?mouse ?screen-size) 0.5) ?offset-speed-mul) ?zoom))))

(deffunction draw-julia-set (?shader ?target)
	; Using a render texture to draw the julia set
	(raylib-begin-texture-mode (expand$ ?target))
		(raylib-clear-background BLACK)
		; Do not use the screen size to draw on the render texture: it is the
		; size of the window, and the render texture is what the shader fills
		(raylib-draw-rectangle 0 0 (raylib-get-screen-width) (raylib-get-screen-height) BLACK)
	(raylib-end-texture-mode)

	(raylib-begin-drawing)
		(raylib-clear-background BLACK)

		; Draw the saved texture and rendered julia set with shader
		(raylib-begin-shader-mode (expand$ ?shader))
			(raylib-draw-texture-ex (expand$ (subseq$ ?target 2 6)) 0.0 0.0 0.0 1.0 WHITE)
		(raylib-end-shader-mode))

; What the keyboard and mouse report, as the facts the rules match
(deffunction read-input ()
	(assert
		(window-should-close (raylib-window-should-close))
		(mouse-position (raylib-get-mouse-position))
		(frame-time (raylib-get-frame-time))
		(point-keys
			(raylib-is-key-pressed KEY_ONE)
			(raylib-is-key-pressed KEY_TWO)
			(raylib-is-key-pressed KEY_THREE)
			(raylib-is-key-pressed KEY_FOUR)
			(raylib-is-key-pressed KEY_FIVE)
			(raylib-is-key-pressed KEY_SIX))
		(view-keys
			(raylib-is-key-pressed KEY_R)
			(raylib-is-mouse-button-down MOUSE_BUTTON_LEFT)
			(raylib-is-mouse-button-down MOUSE_BUTTON_RIGHT))
		(speed-keys
			(raylib-is-key-pressed KEY_SPACE)
			(raylib-is-key-pressed KEY_LEFT)
			(raylib-is-key-pressed KEY_RIGHT))
		(controls-key (raylib-is-key-pressed KEY_F1))))

(defrule find-shader-locations
	(shader $?shader)
	=>
	(assert
		(c-loc (raylib-get-shader-location (expand$ ?shader) "c"))
		(zoom-loc (raylib-get-shader-location (expand$ ?shader) "zoom"))
		(offset-loc (raylib-get-shader-location (expand$ ?shader) "offset"))))

; Press [1 - 6] to change c to a point of interest. With more than one of
; the keys pressed, the first is the one
(defrule change-point-of-interest
	?k <- (point-keys $?before&:(not (member$ TRUE ?before)) TRUE $?)
	(point-of-interest =(+ (length$ ?before) 1) ?x ?y)
	?c <- (c ? ?)
	=>
	(retract ?k ?c)
	(assert
		(point-keys FALSE FALSE FALSE FALSE FALSE FALSE)
		(c ?x ?y)))

; If "R" is pressed, reset zoom and offset
(defrule reset-view
	?k <- (view-keys TRUE ? ?)
	(starting-zoom ?starting-zoom)
	?z <- (zoom ?)
	?o <- (offset ? ?)
	=>
	(retract ?k ?z ?o)
	(assert
		(view-keys FALSE FALSE FALSE)
		(zoom ?starting-zoom)
		(offset 0.0 0.0)))

; Mouse left -> zoom in
(defrule zoom-in
	?k <- (view-keys FALSE TRUE ?)
	(zoom-speed ?zoom-speed)
	(offset-speed-mul ?mul)
	(mouse-position ?mouse-x ?mouse-y)
	(frame-time ?frame-time)
	?z <- (zoom ?zoom)
	?o <- (offset ?x ?y)
	=>
	(retract ?k ?z ?o)
	(bind ?zoom (* ?zoom ?zoom-speed))
	(assert
		(view-keys FALSE FALSE FALSE)
		(zoom ?zoom)
		(offset
			(move-offset ?x ?mouse-x (raylib-get-screen-width) ?mul ?zoom ?frame-time)
			(move-offset ?y ?mouse-y (raylib-get-screen-height) ?mul ?zoom ?frame-time))))

; Mouse right -> zoom out
(defrule zoom-out
	?k <- (view-keys FALSE FALSE TRUE)
	(zoom-speed ?zoom-speed)
	(offset-speed-mul ?mul)
	(mouse-position ?mouse-x ?mouse-y)
	(frame-time ?frame-time)
	?z <- (zoom ?zoom)
	?o <- (offset ?x ?y)
	=>
	(retract ?k ?z ?o)
	(bind ?zoom (/ ?zoom ?zoom-speed))
	(assert
		(view-keys FALSE FALSE FALSE)
		(zoom ?zoom)
		(offset
			(move-offset ?x ?mouse-x (raylib-get-screen-width) ?mul ?zoom ?frame-time)
			(move-offset ?y ?mouse-y (raylib-get-screen-height) ?mul ?zoom ?frame-time))))

; Pause animation (c change)
(defrule pause-animation
	?k <- (speed-keys TRUE ? ?)
	?s <- (increment-speed ?)
	=>
	(retract ?k ?s)
	(assert
		(speed-keys FALSE FALSE FALSE)
		(increment-speed 0)))

(defrule speed-up
	?k <- (speed-keys FALSE ? TRUE)
	?s <- (increment-speed ?speed)
	=>
	(retract ?k ?s)
	(assert
		(speed-keys FALSE FALSE FALSE)
		(increment-speed (+ ?speed 1))))

(defrule slow-down
	?k <- (speed-keys FALSE TRUE FALSE)
	?s <- (increment-speed ?speed)
	=>
	(retract ?k ?s)
	(assert
		(speed-keys FALSE FALSE FALSE)
		(increment-speed (- ?speed 1))))

; Toggle whether or not to show controls
(defrule toggle-controls
	?k <- (controls-key TRUE)
	?s <- (show-controls ?shown)
	=>
	(retract ?k ?s)
	(assert
		(controls-key FALSE)
		(show-controls (not ?shown))))

(defrule render
	(shader $?shader)
	(target $?target)
	(c-loc ?c-loc)
	(zoom-loc ?zoom-loc)
	(offset-loc ?offset-loc)
	?c <- (c ?c-x ?c-y)
	(zoom ?zoom)
	(offset ?offset-x ?offset-y)
	(increment-speed ?speed)
	(show-controls FALSE)
	?w <- (window-should-close FALSE)
	?m <- (mouse-position ? ?)
	?t <- (frame-time ?)
	?p <- (point-keys FALSE FALSE FALSE FALSE FALSE FALSE)
	?v <- (view-keys FALSE FALSE FALSE)
	?s <- (speed-keys FALSE FALSE FALSE)
	?f <- (controls-key FALSE)
	=>
	(retract ?c ?w ?m ?t ?p ?v ?s ?f)
	; Increment c value with time
	(bind ?dc (* (raylib-get-frame-time) ?speed 0.0005))
	(assert (c (+ ?c-x ?dc) (+ ?c-y ?dc)))
	(raylib-set-shader-value (expand$ ?shader) ?c-loc (create$ (+ ?c-x ?dc) (+ ?c-y ?dc)) SHADER_UNIFORM_VEC2)
	(raylib-set-shader-value (expand$ ?shader) ?zoom-loc ?zoom SHADER_UNIFORM_FLOAT)
	(raylib-set-shader-value (expand$ ?shader) ?offset-loc (create$ ?offset-x ?offset-y) SHADER_UNIFORM_VEC2)

	(draw-julia-set ?shader ?target)
	(raylib-end-drawing)
	(read-input))

(defrule render-with-controls
	(shader $?shader)
	(target $?target)
	(c-loc ?c-loc)
	(zoom-loc ?zoom-loc)
	(offset-loc ?offset-loc)
	?c <- (c ?c-x ?c-y)
	(zoom ?zoom)
	(offset ?offset-x ?offset-y)
	(increment-speed ?speed)
	(show-controls TRUE)
	?w <- (window-should-close FALSE)
	?m <- (mouse-position ? ?)
	?t <- (frame-time ?)
	?p <- (point-keys FALSE FALSE FALSE FALSE FALSE FALSE)
	?v <- (view-keys FALSE FALSE FALSE)
	?s <- (speed-keys FALSE FALSE FALSE)
	?f <- (controls-key FALSE)
	=>
	(retract ?c ?w ?m ?t ?p ?v ?s ?f)
	; Increment c value with time
	(bind ?dc (* (raylib-get-frame-time) ?speed 0.0005))
	(assert (c (+ ?c-x ?dc) (+ ?c-y ?dc)))
	(raylib-set-shader-value (expand$ ?shader) ?c-loc (create$ (+ ?c-x ?dc) (+ ?c-y ?dc)) SHADER_UNIFORM_VEC2)
	(raylib-set-shader-value (expand$ ?shader) ?zoom-loc ?zoom SHADER_UNIFORM_FLOAT)
	(raylib-set-shader-value (expand$ ?shader) ?offset-loc (create$ ?offset-x ?offset-y) SHADER_UNIFORM_VEC2)

	(draw-julia-set ?shader ?target)
		(raylib-draw-text "Press Mouse buttons right/left to zoom in/out and move" 10 15 10 RAYWHITE)
		(raylib-draw-text "Press KEY_F1 to toggle these controls" 10 30 10 RAYWHITE)
		(raylib-draw-text "Press KEYS [1 - 6] to change point of interest" 10 45 10 RAYWHITE)
		(raylib-draw-text "Press KEY_LEFT | KEY_RIGHT to change speed" 10 60 10 RAYWHITE)
		(raylib-draw-text "Press KEY_SPACE to stop movement animation" 10 75 10 RAYWHITE)
		(raylib-draw-text "Press KEY_R to recenter the camera" 10 90 10 RAYWHITE)
	(raylib-end-drawing)
	(read-input))

(defrule die
	(window-should-close TRUE)
	(shader $?shader)
	(target $?target)
	=>
	(raylib-unload-shader (expand$ ?shader))
	(raylib-unload-render-texture (expand$ ?target))
	(raylib-close-window)
	(exit))

(reset)
(run)
