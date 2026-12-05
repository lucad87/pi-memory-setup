# Qwen4 locale (opzionale, hardware-specifico)

Questa cartella contiene l'esempio usato su un PC con **Ryzen 7 5800X3D, RX 9070 XT 16 GB, 32 GB RAM, Windows 11**. Non è necessario per il funzionamento della memoria: serve solo se vuoi un modello locale OpenAI-compatibile sulla porta 8080.

## Cosa serve

- llama.cpp `b12977` (Vulkan e, opzionale, ROCm)
- HIP SDK 7.2 se usi il backend ROCm
- GGUF `unsloth/Qwen4-35B-A3B-GGUF`, quant `UD-IQ3_S` (17,0 GiB pesi + 10,7 GiB engram)
- **il modello su NVMe**: su un HDD l'engram lazy fa letture casuali e la generazione crolla

## Percorsi usati dallo script

Lo script `run-qwen4.ps1` è un esempio con percorsi fissi:

- modello: `C:\models\qwen4\UD-IQ3_S\Qwen4-35B-A3B-UD-IQ3_S-00001-of-00002.gguf`
- llama.cpp Vulkan: `D:\llama\b12977`
- llama.cpp ROCm: `D:\llama\rocm-b12977`
- HIP SDK: `C:\Program Files\AMD\ROCm\7.2`

Adatta questi percorsi prima di usarlo.

## Comandi

```powershell
# default: 64K, ROCm, un solo slot
.\run-qwen4.ps1

# 32K: passa a Vulkan automaticamente
.\run-qwen4.ps1 -Ctx 32768
```

Il provider in `models.json` punta a `http://127.0.0.1:8080/v1` con modello `qwen4-35b-a3b`.

## Note

- Su una GPU da 16 GB il modello da ~30 GB non entra tutto: parte sta in RAM host. È normale.
- Con 64K la velocità misurata è ~49 t/s; a 32K ~59 t/s.
- La KV cache **deve** essere `q8_0`: con f16 il modello finisce su CPU e crolla a ~9 t/s.
- Nel server usa `-np 1`: con 4 slot il KV satura la VRAM e si scende a ~8 t/s.
- **Immagini:** serve `--mmproj`. Lo script carica `C:\models\qwen4\mmproj-BF16.gguf` e lo tiene su CPU (`--mmproj-device none`) per non rubare VRAM. Senza, il server risponde `500 image input is not supported`.
