; raylib [shaders] example - mandelbrot set
;
; A port of examples/shaders/shaders_mandelbrot_set.c from raylib. The
; fragment shader draws the Mandelbrot set; the mouse buttons zoom and move,
; and the keys jump to a point of interest, change the number of iterations
; or reset the view.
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
; Example originally created by Jordi Santonja, based on previous work by
; Josh Colclough.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - mandelbrot set")
(raylib-set-target-fps 60)

(deffacts init
	(shader (raylib-load-shader-from-memory FALSE "#version 100

#define PI 3.1415926535897932384626433832795

precision highp float;

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

uniform vec2 offset;            // Offset of the scale
uniform float zoom;             // Zoom of the scale
// NOTE: Maximum number of shader for-loop iterations depend on GPU,
// For example, on RasperryPi for this examply only supports up to 60
uniform int maxIterations;      // Max iterations per pixel

const float max = 4.0;          // We consider infinite as 4.0: if a point reaches a distance of 4.0 it will escape to infinity
const float max2 = max*max;     // Square of max to avoid computing square root

// WebGL shaders for loop iteration limit only const
const int maxIterationsLimit = 20000;

void main()
{
    // The pixel coordinates are scaled so they are on the mandelbrot scale
    // NOTE: fragTexCoord already comes as normalized screen coordinates but offset must be normalized before scaling and zoom
    vec2 c = vec2((fragTexCoord.x - 0.5)*2.5, (fragTexCoord.y - 0.5)*1.5)/zoom;
    c.x += offset.x;
    c.y += offset.y;
    float a = 0.0;
    float b = 0.0;

    // The Mandelbrot set is a two-dimensional set defined in the complex plane on which the iteration of the function
    // Fc(z) = z^2 + c on the complex numbers c from the plane does not diverge to infinity starting at z = 0
    // Here: z = a + bi. Iterations: z -> z^2 + c = (a + bi)^2 + (c.x + c.yi) = (a^2 - b^2 + c.x) + (2ab + c.y)i

    for (int iter = 0; iter < maxIterationsLimit; iter++)
    {
        float aa = a*a;
        float bb = b*b;
        if (iter >= maxIterations)
        {
            gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
            return;
        }
        if (aa + bb > max2)
        {
            float normR = float(iter - (iter/55)*55)/55.0;
            float normG = float(iter - (iter/69)*69)/69.0;
            float normB = float(iter - (iter/40)*40)/40.0;

            gl_FragColor = vec4(sin(normR*PI), sin(normG*PI), sin(normB*PI), 1.0);
            return;
        }

        float twoab = 2.0*a*b;
        a = aa - bb + c.x;
        b = twoab + c.y;
    }

    gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
}"))
	; A render texture for the shader to draw on
	(target (raylib-load-render-texture (raylib-get-screen-width) (raylib-get-screen-height)))

	; A few good interesting places: the key that jumps to each, counted
	; from 1, its offset and its zoom
	(point-of-interest 1 -1.76826775 -0.00422996283 28435.9238)
	(point-of-interest 2 0.322004497 -0.0357099883 56499.7266)
	(point-of-interest 3 -0.748880744 -0.0562955774 9237.59082)
	(point-of-interest 4 -1.78385007 -0.0156200649 14599.5283)
	(point-of-interest 5 -0.0985441282 -0.924688697 26259.8535)
	(point-of-interest 6 0.317785531 -0.0322612226 29297.9258)

	(zoom-speed 1.01)
	(offset-speed-mul 2.0)
	(starting-zoom 0.6)
	(starting-offset -0.5 0.0)

	(offset -0.5 0.0)
	(zoom 0.6)
	; Depending on the zoom the maximum number of iterations must be adapted
	; to get more detail as we zoom in. The solution is not perfect, so a
	; control has been added to increase or decrease the number of
	; iterations with UP and DOWN
	(max-iterations-multiplier 166.5)
	(show-controls TRUE)

	(window-should-close FALSE)
	(mouse-position 0.0 0.0)
	(frame-time 0.0)
	; Whether each of the keys 1 to 6 was pressed, then KEY_R, and whether
	; the left and right mouse buttons are down
	(view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
	; Whether KEY_UP and KEY_DOWN were pressed
	(iteration-keys FALSE FALSE)
	; Whether KEY_F1 was pressed
	(controls-key FALSE))

; The camera moves at a velocity that is the distance of the mouse from the
; center of the screen, with a magnitude that depends on the zoom
(deffunction move-offset (?offset ?mouse ?screen-size ?offset-speed-mul ?zoom ?frame-time)
	(+ ?offset (* ?frame-time (/ (* (- (/ ?mouse ?screen-size) 0.5) ?offset-speed-mul) ?zoom))))

(deffunction draw-mandelbrot-set (?shader ?target)
	; Using a render texture to draw the mandelbrot set
	(raylib-begin-texture-mode (expand$ ?target))
		(raylib-clear-background BLACK)
		; Do not use the screen size to draw on the render texture: it is the
		; size of the window, and the render texture is what the shader fills
		(raylib-draw-rectangle 0 0 (raylib-get-screen-width) (raylib-get-screen-height) BLACK)
	(raylib-end-texture-mode)

	(raylib-begin-drawing)
		(raylib-clear-background BLACK)

		; Draw the saved texture and rendered mandelbrot set with shader
		(raylib-begin-shader-mode (expand$ ?shader))
			(raylib-draw-texture-ex (expand$ (subseq$ ?target 2 6)) 0.0 0.0 0.0 1.0 WHITE)
		(raylib-end-shader-mode))

; Send the view to the shader
(deffunction set-shader-values (?shader ?zoom-loc ?offset-loc ?max-iterations-loc
                                ?zoom ?offset-x ?offset-y ?multiplier)
	(raylib-set-shader-value (expand$ ?shader) ?zoom-loc ?zoom SHADER_UNIFORM_FLOAT)
	(raylib-set-shader-value (expand$ ?shader) ?offset-loc (create$ ?offset-x ?offset-y) SHADER_UNIFORM_VEC2)
	; As we zoom in, increase the number of max iterations to get more detail
	; Aproximate formula, but it works-ish
	(raylib-set-shader-value (expand$ ?shader) ?max-iterations-loc
		(integer (* (sqrt (* 2.0 (sqrt (abs (- 1.0 (sqrt (* 37.5 ?zoom))))))) ?multiplier))
		SHADER_UNIFORM_INT))

; What the keyboard and mouse report, as the facts the rules match
(deffunction read-input ()
	(assert
		(window-should-close (raylib-window-should-close))
		(mouse-position (raylib-get-mouse-position))
		(frame-time (raylib-get-frame-time))
		(view-keys
			(raylib-is-key-pressed KEY_ONE)
			(raylib-is-key-pressed KEY_TWO)
			(raylib-is-key-pressed KEY_THREE)
			(raylib-is-key-pressed KEY_FOUR)
			(raylib-is-key-pressed KEY_FIVE)
			(raylib-is-key-pressed KEY_SIX)
			(raylib-is-key-pressed KEY_R)
			(raylib-is-mouse-button-down MOUSE_BUTTON_LEFT)
			(raylib-is-mouse-button-down MOUSE_BUTTON_RIGHT))
		(iteration-keys (raylib-is-key-pressed KEY_UP) (raylib-is-key-pressed KEY_DOWN))
		(controls-key (raylib-is-key-pressed KEY_F1))))

(defrule find-shader-locations
	(shader $?shader)
	=>
	(assert
		(zoom-loc (raylib-get-shader-location (expand$ ?shader) "zoom"))
		(offset-loc (raylib-get-shader-location (expand$ ?shader) "offset"))
		(max-iterations-loc (raylib-get-shader-location (expand$ ?shader) "maxIterations"))))

; Press [1 - 6] to jump to a point of interest. With more than one of the
; keys pressed, the first is the one
(defrule change-point-of-interest
	?k <- (view-keys $?before&:(not (member$ TRUE ?before)) TRUE $?after&:(>= (length$ ?after) 3))
	(point-of-interest =(+ (length$ ?before) 1) ?x ?y ?point-zoom)
	?z <- (zoom ?)
	?o <- (offset ? ?)
	=>
	(retract ?k ?z ?o)
	(assert
		(view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
		(zoom ?point-zoom)
		(offset ?x ?y)))

; If "R" is pressed, reset zoom and offset
(defrule reset-view
	?k <- (view-keys FALSE FALSE FALSE FALSE FALSE FALSE TRUE ? ?)
	(starting-zoom ?starting-zoom)
	(starting-offset ?starting-x ?starting-y)
	?z <- (zoom ?)
	?o <- (offset ? ?)
	=>
	(retract ?k ?z ?o)
	(assert
		(view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
		(zoom ?starting-zoom)
		(offset ?starting-x ?starting-y)))

; Mouse left -> zoom in
(defrule zoom-in
	?k <- (view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE TRUE ?)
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
		(view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
		(zoom ?zoom)
		(offset
			(move-offset ?x ?mouse-x (raylib-get-screen-width) ?mul ?zoom ?frame-time)
			(move-offset ?y ?mouse-y (raylib-get-screen-height) ?mul ?zoom ?frame-time))))

; Mouse right -> zoom out
(defrule zoom-out
	?k <- (view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE TRUE)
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
		(view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
		(zoom ?zoom)
		(offset
			(move-offset ?x ?mouse-x (raylib-get-screen-width) ?mul ?zoom ?frame-time)
			(move-offset ?y ?mouse-y (raylib-get-screen-height) ?mul ?zoom ?frame-time))))

; Change number of max iterations with UP and DOWN keys
; WARNING: Increasing the number of max iterations greatly reduces performance
(defrule more-iterations
	?k <- (iteration-keys TRUE ?)
	?m <- (max-iterations-multiplier ?multiplier)
	=>
	(retract ?k ?m)
	(assert
		(iteration-keys FALSE FALSE)
		(max-iterations-multiplier (* ?multiplier 1.4))))

(defrule fewer-iterations
	?k <- (iteration-keys FALSE TRUE)
	?m <- (max-iterations-multiplier ?multiplier)
	=>
	(retract ?k ?m)
	(assert
		(iteration-keys FALSE FALSE)
		(max-iterations-multiplier (/ ?multiplier 1.4))))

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
	(zoom-loc ?zoom-loc)
	(offset-loc ?offset-loc)
	(max-iterations-loc ?max-iterations-loc)
	(zoom ?zoom)
	(offset ?offset-x ?offset-y)
	(max-iterations-multiplier ?multiplier)
	(show-controls FALSE)
	?w <- (window-should-close FALSE)
	?m <- (mouse-position ? ?)
	?t <- (frame-time ?)
	?v <- (view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
	?i <- (iteration-keys FALSE FALSE)
	?f <- (controls-key FALSE)
	=>
	(retract ?w ?m ?t ?v ?i ?f)
	(set-shader-values ?shader ?zoom-loc ?offset-loc ?max-iterations-loc
		?zoom ?offset-x ?offset-y ?multiplier)

	(draw-mandelbrot-set ?shader ?target)
	(raylib-end-drawing)
	(read-input))

(defrule render-with-controls
	(shader $?shader)
	(target $?target)
	(zoom-loc ?zoom-loc)
	(offset-loc ?offset-loc)
	(max-iterations-loc ?max-iterations-loc)
	(zoom ?zoom)
	(offset ?offset-x ?offset-y)
	(max-iterations-multiplier ?multiplier)
	(show-controls TRUE)
	?w <- (window-should-close FALSE)
	?m <- (mouse-position ? ?)
	?t <- (frame-time ?)
	?v <- (view-keys FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE FALSE)
	?i <- (iteration-keys FALSE FALSE)
	?f <- (controls-key FALSE)
	=>
	(retract ?w ?m ?t ?v ?i ?f)
	(set-shader-values ?shader ?zoom-loc ?offset-loc ?max-iterations-loc
		?zoom ?offset-x ?offset-y ?multiplier)

	(draw-mandelbrot-set ?shader ?target)
		(raylib-draw-text "Press Mouse buttons right/left to zoom in/out and move" 10 15 10 RAYWHITE)
		(raylib-draw-text "Press F1 to toggle these controls" 10 30 10 RAYWHITE)
		(raylib-draw-text "Press [1 - 6] to change point of interest" 10 45 10 RAYWHITE)
		(raylib-draw-text "Press UP | DOWN to change number of iterations" 10 60 10 RAYWHITE)
		(raylib-draw-text "Press R to recenter the camera" 10 75 10 RAYWHITE)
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
