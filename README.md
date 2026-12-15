# Backups

This branch holds snapshots of the project taken at earlier points in development. It contains only these backups, with no working project files.

Each snapshot keeps the folder structure it had when it was taken.

| Entry | Taken before / contents |
|---|---|
| `before_round_0827/` | Project tree before the development round started at 08:27. |
| `before_missions_pads/` | Project tree before the missions and ground-pad upgrades work. |
| `before_main_menu/` | Project tree before the main menu work. |
| `before_joystick_fix/` | Project tree before the joystick fix. |
| `wip_pads_missions_tests/` | Work-in-progress test scripts from the pads and missions work. |
| `uid_backup/` | Two saved `.uid` files (`big_number.gd.uid`, `character_drawer.gd.uid`). |
| `housekeeping-20261215/` | Project tree before the housekeeping pass on 2026-12-15. Its nested git history folder is not stored here; those commits are in the history of `main`. |
| `before_round3/` | Project tree, including its debug build output, before round 3. |
| `before_redesign_step1/` | Project tree before redesign step 1. Its nested git history folder is not stored here; that history is in `before_redesign_step1.bundle`. |
| `before_redesign_step1.bundle` | Git bundle with the full repository history up to the state before redesign step 1. |
| `before_redesign_step2/` | `tree/`: project tree before redesign step 2 (nested git history folder not stored here). `repo.bundle`: git bundle with the full repository history up to that state. |
| `review_shots.gd` | Screenshot capture script kept from an earlier review. |
| `save_before_final_1142.json` | Game save file kept before the final changes at 11:42. |
| `shots_before.txt`, `shots_before.err` | Output and error logs of an earlier screenshot capture run. |

To restore the history from a bundle: `git clone <bundle file> <folder>`.
