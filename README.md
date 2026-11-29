# Bracketed Text – plugin for MuseScore Studio

Hand-written, jazz-style bracketed text for MuseScore Studio, like the labels copyists write on lead sheets and big band parts: *(Intro)*, *(Walk)*, *(To Coda)*, *(Vamp till cue)*.

![Examples of bracketed text](media/example.png)

Demo video: [media/bracketed_text_plugin_demo.mp4](media/bracketed_text_plugin_demo.mp4)

## Styles

- **Line above**: the text sits under a line joining the brackets, placed above the staff.
- **Line below**: the text sits over a line joining the brackets, placed below the staff.
- **Boxed**: line above and below.
- **None**: plain text in the same hand-written font.

The bracket always fits the length of the text: the plugin uses the real letter widths (and kerning) of the font to place the line segments, so the line is continuous and never sticks out past the closing bracket. Barlines are hidden behind the whole bracket, not only behind the letters.

## Requirements

- MuseScore Studio 4.6 or later (Mac, Windows, Linux).
- Nothing else: the plugin uses **Finale Broadway Text**, which is included in MuseScore Studio.
- If **Finale Broadway Legacy Text** by MakeMusic is installed on your computer, the plugin uses it instead (it has the classic "Broadway Copyist" look with small caps). It is free, released under the SIL Open Font License, and part of the MakeMusic font pack: [MakeMusic Fonts and Licensing Information](https://makemusic.zendesk.com/hc/en-us/articles/1500013053461).

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. Copy the **BracketedText** folder into your MuseScore plugins folder:
   - Mac: `Documents/MuseScore4/Plugins`
   - Windows: `Documents\MuseScore4\Plugins`
3. Restart MuseScore Studio.
4. Go to **Home → Plugins**, click **Bracketed Text** and then **Enable**.

## Usage

1. Select a note, a rest or a measure.
2. Open **Plugins → Composing/arranging tools → Bracketed Text**.
3. Type the text, choose the bracket style and press **Insert**.

You can also choose the size, bold, staff or system text, and above or below the staff. One Undo removes the whole text.

## License

GPL v3. No font is included in this repository: the Finale fonts belong to MakeMusic and are distributed under the SIL Open Font License.

Author: Roberto Prezioso
