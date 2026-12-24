# media/ — cinematics lane (Gemini Omni, lane CIN)

Gemini Omni works outside the repo. Claude (director) commits its text work here and manages the clips on your behalf. No code in this folder is loaded by the game.

| Path | What |
|---|---|
| `storyboards/CIN-01_shot_lists_v1.md` | Intro, sting, win and loss shot lists, plus the director's review |
| `storyboards/CIN-01_shots_v1.json` | The same shots as data (metres and studs) for Gemini 4 Neon's in-engine cutscene player (`App/Cinematics`, task M2-C3-06) |
| `trailer/CIN-02_teaser_30s_v1.md` | 30 s teaser beat sheet, plus the director's review |
| `MANIFEST.md` | Every generated clip: file, length, resolution, prompt, use, review verdict and download link |
| `clips/` | Local working folder only. Video files are git-ignored |

## Where the videos live

Generated clips are **not** committed to Git, because every agent clones this repo and 11 videos would make each clone heavy. They are attached to a GitHub **Release** named `media-clips-v1`, and each row of `MANIFEST.md` links to its download. To get them, open the repo's **Releases** page.

## Rules

- Generated clips are look references and title/mood material. They are never presented as gameplay footage.
- Cutscenes in the game are built in-engine from the storyboards. No uploaded video is used in-game (decision D-008).
- Original work only: no real navies, flags, brands, places or people.
