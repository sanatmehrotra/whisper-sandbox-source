# Whisper Sandbox

A standalone sandbox for Windows and Linux that translates speech directly into English. It runs OpenAI's multilingual Whisper tiny weights in a local whisper.cpp CPU worker. The worker loads the model once. The browser records or imports audio and converts it to mono 16 kHz WAV before sending it to the worker through the sandbox Node server.

## Manual Render setup

Extract the source ZIP and upload its contents to the root of a separate GitHub repository. Keep the samples folder intact. In the Render dashboard choose **New > Web Service**, connect that repository, and select the following settings.

| Setting | Value |
| --- | --- |
| Language | Node |
| Root directory | Leave blank when the files are at the repository root |
| Build command | `bash setup-linux.sh` |
| Start command | `node server.mjs` |
| Health check path | `/api/status` |

Open the assigned HTTPS address and allow microphone access. Load the English and Hinglish samples, use **Run 5 times**, then try a recording in your own voice and export the results. Anyone with the public URL can submit audio. The service accepts one translation at a time. If busy, retry the same clip once the current request finishes.

GitHub holds the sandbox code, setup scripts and a short attributed Hinglish test sample. During the Linux build, setup downloads a pinned whisper.cpp source archive, compiles the CPU worker, and copies the English sample. It downloads the multilingual tiny weights and verifies their SHA-256 checksum. Temporary source and build tools are discarded after setup. The deployed service keeps the compiled worker and weights on its filesystem and loads the model once per process. No speech API credentials or model download on the tester’s device are needed.

## Windows setup

Double-click **Start sandbox.cmd**. Keep its window open while testing. The launcher opens your default browser at [127.0.0.1:48154](http://127.0.0.1:48154). Use Edge or Chrome for testing the microphone and allow microphone access when recording. To stop the server, press Ctrl+C in the launcher window.

The project uses Windows x64 and Node.js 22 or newer. The model and native runtime are already installed on this computer. To reinstall them in a fresh copy, run this from PowerShell in the sandbox directory.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Setup.ps1
~~~

Setup verifies SHA-256 checksums for the pinned Windows runtime and model. It fetches the English clip. Setup also copies the bundled Hinglish sample into .runtime. Transcription works without an internet connection once setup is complete. Audio, transcripts, and history remain in memory until you use a save or export control.

## Run a comparison

1. Load the **English** or **Hinglish** sample. You can also record or upload a clip up to 3 minutes. Recording starts English translation when you click **Stop & translate**.
2. Speak in English or another supported language. Whisper automatically selects a starting language and produces English text in one decoding pass.
3. Use **Run 5 times** to see the median, slowest run, and how many stayed at or below 2 s. A microphone run measures from Stop through audio preparation and transcript display. For an uploaded or sample clip, the browser prepares the audio before you click Transcribe and shows that cost separately. Worker round trip is part of server time. Worker startup is a separate measurement.
4. Enter an English reference to compare wording. Word error rate counts wording differences even when a translation preserves the meaning. Compare mixed-language output against the recording.
5. Save the WAV and use the same audio with your existing Azure workflow. Compare final transcript timing, WER, missed or invented words, and the worst observed latency. Use speakers and clip lengths that represent your users, including noisy audio and jargon. Repeat on the target host and at expected concurrency before treating 2 s as a hard maximum. Separately compare time to first partial transcript if your product needs live text.

To repeat the automated local HTTP benchmark while the UI is running, open another terminal in this folder.

~~~powershell
node benchmark.mjs 10
~~~

The terminal benchmark sends prepared WAVs and includes localhost round-trip time. Browser audio preparation, rendering, microphone permissions, remote network latency, and streaming partial results have their own costs.

## Local baseline

The sandbox uses multilingual Whisper tiny with automatic language detection, beam search, and decoding retries enabled. It uses one warm worker and one English translation pass per clip. These figures are for uploaded samples on an Intel Core i5-13420H, using four CPU threads and a warm model.

| Clip | Warm runs | Median | Slowest | At or below 2 s | WER |
| --- | ---: | ---: | ---: | ---: | ---: |
| English · 11.00 s | 3 | 993 ms | 995 ms | 3/3 | 0% |
| Hinglish · 5.55 s | 3 | 1,298 ms | 1,471 ms | 3/3 | 114.3% |
| English followed by Hinglish · 16.80 s | 3 | 1,360 ms | 1,420 ms | 3/3 | 55.6% |

English matched the reference. The standalone Hinglish translation mentioned five tabs in the workspace but omitted view buttons and invented words. On the combined clip, the English portion was correct and the Hinglish portion was mistranslated. The browser recording path was verified with a known audio source. The timer displayed 5 s after 5.10 s of wall time, the recording contained 5.02 s of audio, and the English transcription returned in 0.67 s after stopping. The physical microphone and Azure were outside this verification.

The server logs the detected language, audio duration, audio peak, and timing for each run. Logs contain no audio or transcript content. When launched from a terminal, diagnostics appear in that terminal. The background launch for the current test writes to .runtime/diagnostics.log and .runtime/errors.log.


## Latest local review

Three warm runs per sample produced median HTTP times of 1.60 s for English, 2.05 s for Hinglish and 1.98 s for the combined clip. Six of nine met the 2 s target. A separate 180 s repeated-English clip took 17.21 s on the server. English matched the reference. Both mixed-language examples lost meaning. Measure again on the chosen Render instance from a tester’s browser.

## Sources

- [OpenAI Whisper model and usage](https://github.com/openai/whisper)
- [whisper.cpp Windows build b5907](https://github.com/ggml-org/whisper.cpp/releases/tag/b5907)
- [Multilingual tiny model file](https://huggingface.co/ggerganov/whisper.cpp/blob/main/ggml-tiny.bin)
- [English sample distributed with whisper.cpp](https://github.com/ggml-org/whisper.cpp/blob/b5907/samples/jfk.wav)
- [MUCS 2021 Hindi–English source dataset](https://www.openslr.org/104/) and [test split distribution](https://huggingface.co/datasets/dianavdavidson/MUCS-Hinglish). Sample and transcript for segment 103085_w5Jyq3XMbb3WwiKQ_0006 are distributed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

