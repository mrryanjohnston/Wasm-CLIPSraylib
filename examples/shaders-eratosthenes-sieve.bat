; raylib [shaders] example - eratosthenes sieve
;
; A port of examples/shaders/shaders_eratosthenes_sieve.c from raylib. The
; sieve of Eratosthenes runs in the fragment shader: every pixel is a number,
; and the primes are the ones left lit.
;
; Everything the rules decide on is a fact: the render rule draws a frame
; and asserts whether the window should close, which either it or the die
; rule matches.
;
; The browser gives raylib OpenGL ES 2, so the shader is raylib's GLSL 100
; version of it, and is loaded from a string for there to be no file to fetch.
;
; Example originally created by ProfJski, reviewed by Ramon Santamaria.

(raylib-init-window 800 450 "CLIPSraylib [shaders] example - eratosthenes sieve")
(raylib-set-target-fps 60)

(deffacts init
	(target (raylib-load-render-texture 800 450))
	(shader (raylib-load-shader-from-memory FALSE "#version 100

precision mediump float;

/*************************************************************************************

  The Sieve of Eratosthenes -- a simple shader by ProfJski
  An early prime number sieve: https://en.wikipedia.org/wiki/Sieve_of_Eratosthenes

  The screen is divided into a square grid of boxes, each representing an integer value
  Each integer is tested to see if it is a prime number.  Primes are colored white
  Non-primes are colored with a color that indicates the smallest factor which evenly divdes our integer

  You can change the scale variable to make a larger or smaller grid
  Total number of integers displayed = scale squared, so scale = 100 tests the first 10,000 integers

  WARNING: If you make scale too large, your GPU may bog down!

***************************************************************************************/

// Input vertex attributes (from vertex shader)
varying vec2 fragTexCoord;
varying vec4 fragColor;

// Make a nice spectrum of colors based on counter and maxSize
vec4 Colorizer(float counter, float maxSize)
{
    float red = 0.0, green = 0.0, blue = 0.0;
    float normsize = counter/maxSize;

    red = smoothstep(0.3, 0.7, normsize);
    green = sin(3.14159*normsize);
    blue = 1.0 - smoothstep(0.0, 0.4, normsize);

    return vec4(0.8*red, 0.8*green, 0.8*blue, 1.0);
}

void main()
{
    vec4 color = vec4(1.0);
    float scale = 1000.0; // Makes 100x100 square grid. Change this variable to make a smaller or larger grid
    float value = scale*floor(fragTexCoord.y*scale) + floor(fragTexCoord.x*scale);  // Group pixels into boxes representing integer values
    int valuei = int(value);

    //if ((valuei == 0) || (valuei == 1) || (valuei == 2)) gl_FragColor = vec4(1.0);
    //else
    {
        //for (int i = 2; (i < int(max(2.0, sqrt(value) + 1.0))); i++)
        // NOTE: On GLSL 100 for loops are restricted and loop condition must be a constant
        // Tested on RPI, it seems loops are limited around 60 iteractions
        for (int i = 2; i < 48; i++)
        {
            if ((value - float(i)*floor(value/float(i))) <= 0.0)
            {
                gl_FragColor = Colorizer(float(i), scale);
                //break;    // Uncomment to color by the largest factor instead
            }
        }
    }
}"))
	(window-should-close FALSE))

(defrule render
	(target $?target)
	(shader $?shader)
	?w <- (window-should-close FALSE)
	=>
	(retract ?w)
	; a blank texture for the shader to draw on
	(raylib-begin-texture-mode (expand$ ?target))
		(raylib-clear-background BLACK)
		(raylib-draw-rectangle 0 0 (raylib-get-screen-width) (raylib-get-screen-height) BLACK)
	(raylib-end-texture-mode)

	(raylib-begin-drawing)
		(raylib-clear-background RAYWHITE)
		(raylib-begin-shader-mode (expand$ ?shader))
			; a render texture is stored upside down, hence the negative height
			(raylib-draw-texture-rec (expand$ (subseq$ ?target 2 6))
				0 0 (nth$ 3 ?target) (* -1 (nth$ 4 ?target)) 0.0 0.0 WHITE)
		(raylib-end-shader-mode)
	(raylib-end-drawing)
	(assert (window-should-close (raylib-window-should-close))))

(defrule die
	(window-should-close TRUE)
	(target $?target)
	(shader $?shader)
	=>
	(raylib-unload-shader (expand$ ?shader))
	(raylib-unload-render-texture (expand$ ?target))
	(raylib-close-window)
	(exit))

(reset)
(run)
