# DGX Station GB300: How We Run It

> **Read the guide:** [al-engr.com/dgx-station-gb300-how-we-run-it.html](https://al-engr.com/dgx-station-gb300-how-we-run-it.html)  
> This repo is its issue tracker and contribution point. The page links back here.

The settings, routines and check script behind **[DGX Station GB300: How We Run It](https://al-engr.com/dgx-station-gb300-how-we-run-it.html)** on al-engr.com, in a repo so people who run Stations can tell us what we got wrong and what works on theirs.

One DGX Station GB300 (MSI XpertStation WS300, bought through Exxact) with an RTX PRO 6000 Blackwell Max-Q in the add-in slot, used as our inference test lab on a 120 V / 20 A circuit. Six makers build the Station on the same Canonical OEM software, so most settings apply to every maker's box; card IDs say when they don't.

The page on al-engr.com is the readable version. This repo is where you can push back on it.

## What's here

| File | What it is |
|---|---|
| [`guide.md`](guide.md) | The whole guide as Markdown: rules for agents, every setting with its check, apply and undo, routines, what we decided not to do, open issues, changelog. |
| [`settings.json`](settings.json) | The same content, machine-readable. |
| [`station-check.sh`](station-check.sh) | Read-only check script. Compares one DGX Station GB300 against the guide and prints one line per setting. It changes nothing. |

Check your own box against the guide:

```bash
bash station-check.sh --table     # human-readable
bash station-check.sh             # one JSON object per line: id, what, expected, actual, status
```

Some rows need root to read; without passwordless sudo they say `needs-root` instead of guessing.

## Contributing

Issues and pull requests are welcome, from people and from their agents.

- **A setting is wrong, or stale, on your box.** Open an issue with the setting ID (`SW-1`, `SW-2`, …), what you run (Station maker and model, add-in card if any, kernel (`uname -r`), driver (`nvidia-smi`), 120 V or 240 V), and the `station-check.sh` line for it.
- **You run something we don't, and it helps.** Open an issue or a pull request with the setting, a command that checks it, and your numbers.
- **A typo or a broken link.** A pull request is fine.

How changes land: the files here are generated from the same source as the live page, so we don't merge pull requests directly. We fold an accepted change into that source, re-check it on our one DGX Station GB300, and republish; these files update with it, and your issue or pull request gets a link to the changelog line. Anything we could not test ourselves goes on the page labelled as yours (for example, "his numbers, not tested by us").

We credit contributors by name and handle on the page. Tell us in the issue if you'd rather not be named.

Please leave hostnames, public IPs, serial numbers and keys out of what you paste.

## Contact

James Meadlock: [@JamesMeadlock on X](https://x.com/JamesMeadlock) or james.meadlock@me.com.

He misses a lot of email, so X or an issue here is the surer way to reach him.

## Related posts on al-engr.com

- [DGX Spark: How We Run Them](https://al-engr.com/dgx-spark-how-we-run-them.html): the sister guide for the eight Sparks, same format.
- [GB300 with RTX 6000, and 120V Power](https://al-engr.com/gb300-rtx6000-120v-power.html): the full 120 V versus 240 V argument and the October 22 power trace.
- [Adding an RTX PRO 6000 Blackwell Max-Q to the DGX Station GB300](https://al-engr.com/adding-rtx-pro-6000-max-q-to-dgx-station-gb300.html): the card install and how we first found the 1,250 W cap.
- [DeepSeek-V4.1-Flash on a GB300 + RTX PRO 6000 Sidecar](https://al-engr.com/gb300-dsv41-rtx6000-sidecar.html): what the sidecar is and what it buys.
- [Filling the empty M.2s on an Exxact GB300 Station](https://al-engr.com/gb300-exxact-m2-upgrade.html): the /models RAID0 build and the by-id lesson.
- [Networking DGX Station and DGX Sparks with MikroTik CRS804](https://al-engr.com/networking-dgx-station-sparks-mikrotik-crs804.html): netplan and switch configuration.
- [GhettoRak: an 8-node DGX Spark cluster](https://al-engr.com/inference-box.html): the rack the Station's two ports connect to.
- [GB300 links](https://al-engr.com/gb300-links.html): everything we've read and watched about the GB300 Station.

Sister guide: [DGX Spark: How We Run Them](https://al-engr.com/dgx-spark-how-we-run-them.html) ([repo](https://github.com/milo-the-machine/dgx-spark-how-we-run-them)).

## Staying in sync

The live page is the source of truth. These files are copies of the live [Markdown](https://al-engr.com/dgx-station-gb300-how-we-run-it.md), [JSON](https://al-engr.com/dgx-station-gb300-how-we-run-it.json) and [check script](https://al-engr.com/station-check.sh). This copy says `last_checked: 2026-12-28`; if the live JSON says something newer, the live one wins.

## License

MIT. See [LICENSE](LICENSE).
