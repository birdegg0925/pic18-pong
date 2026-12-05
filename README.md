# Two-player Pong on a PIC18

We built this game for our third-year Microprocessors lab. It runs on an EasyPIC PRO v7 board with a PIC18F87K22. Each player moves a paddle with one of the knobs on the board. The court, ball and score all fit on a 128 × 64 Winstar graphic LCD.

## Running the game

1. With the board powered off, fit the graphic LCD to **CN16** and leave the small character LCD disconnected. Set jumper **J5 to RA1** for the left knob (P2) and **J6 to RF2** for the right knob (P3). Leave the PORTA pull-up/pull-down switch for **RA1** in its **middle** position, so that no pull resistor loads the left knob. Enable the graphic LCD backlight with **SW4.2**. The Start and Restart buttons use **RE0** and **RE1** with pull-downs and the PORTE button press level set to VCC.
2. In MPLAB X, choose **File → Open Project** and select the whole `Pong_GLCD_Modular.X` folder. The project uses PIC18 assembly and the `pic-as` assembler. We built this version with MPLAB X 6.35 and pic-as 3.10.
3. Select the PICkit 4 connected to the lab board, power the board and choose **Clean and Build**. Once the build succeeds, choose **Make and Program Device**.
4. Look for **READY** and a score of **0–0**. Turn each knob to check that its paddle follows, then press **RE0** to serve. After a missed ball, the other player scores and RE0 starts the next rally. The first player to reach nine wins. Press **RE1** at any time to clear the score and start a fresh match.

## Reading the code

Start with [main.s](Pong_GLCD_Modular.X/main.s). The `start` routine sets up the board and draws the opening screen. The shorter `main_loop` underneath it shows what happens on every game update.

| File | What to look for |
| --- | --- |
| [timer.s](Pong_GLCD_Modular.X/timer.s) | Timer2 interrupts every millisecond. On the twentieth interrupt it sets a flag, allowing the main loop to run one update. |
| [inputs.s](Pong_GLCD_Modular.X/inputs.s) | Reads both knob voltages, converts them to paddle positions and checks for a new press of Start or Restart. |
| [game.s](Pong_GLCD_Modular.X/game.s) | Handles serves, ball movement, rebounds and scoring. Follow `Ball_Step` into `Paddle_Overlap` to see how a hit is decided. |
| [graphics.s](Pong_GLCD_Modular.X/graphics.s) | Draws the court, paddles, ball and score into a screen-sized buffer in the PIC's RAM. |
| [glcd.s](Pong_GLCD_Modular.X/glcd.s) | Compares that image with the last one sent and writes the changed bytes to the display. |
| [board.s](Pong_GLCD_Modular.X/board.s) and [config.s](Pong_GLCD_Modular.X/config.s) | Set up the physical board. The first configures the I/O pins at startup. The second contains the chip configuration, including the clock settings for the 16 MHz crystal and ×4 PLL. |
| [state.s](Pong_GLCD_Modular.X/state.s) and [pong.inc](Pong_GLCD_Modular.X/pong.inc) | Hold the RAM variables and screen buffers, and define shared constants such as the paddle limits and LCD control pins, respectively. |

The order of the calls matters. If a player moves a paddle just as the ball reaches it, the game checks the collision against the paddle position sampled **during that update**. Once the outcome is known, the display code draws the result.

## Testing

The left knob needs the PORTA pull switch for RA1 in its middle position. With that switch at pull-down, the board's 4.7 kΩ resistor loaded the knob: it stopped at 4.71 V and the left paddle covered 38 of its 41 pixels. With the switch in the middle, the knob reaches 4.95 V and the paddle covers all 41 pixels, like the right one (4.96 V).

The game was first written as one source file and then split into the files above. The split added two subroutine calls and changed nothing else. We ran the same 25 cases on both versions in MPLAB SIM. All 25 passed, and the recorded game states and all seven sampled screen images matched.

## Acknowledgements

`config.s` is the configuration file from the course starter project. AI assistants were used to review and check this code.
