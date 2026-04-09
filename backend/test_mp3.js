const { spawn } = require('child_process');
const path = require('path');
const ffmpeg = require('@ffmpeg-installer/ffmpeg');
const fs = require('fs');

const YTDLP_PATH = path.join(__dirname, 'yt-dlp.exe');
const FFMPEG_PATH = ffmpeg.path;
const TEST_URL = 'https://www.youtube.com/watch?v=aqz-KE-bpKQ'; // Video corto de prueba
const OUTPUT_FILE = path.join(__dirname, 'test_output.mp3');

console.log('Iniciando prueba de MP3...');
console.log('yt-dlp:', YTDLP_PATH);
console.log('ffmpeg:', FFMPEG_PATH);

const ytdlp = spawn(YTDLP_PATH, [
    '-f', 'bestaudio',
    '--no-playlist',
    '-o', '-',
    TEST_URL
]);

const converter = spawn(FFMPEG_PATH, [
    '-i', 'pipe:0',
    '-f', 'mp3',
    '-acodec', 'libmp3lame',
    '-y',
    OUTPUT_FILE
]);

ytdlp.stdout.pipe(converter.stdin);

ytdlp.stderr.on('data', (d) => console.log('yt-dlp stderr:', d.toString()));
converter.stderr.on('data', (d) => console.log('ffmpeg stderr:', d.toString()));

converter.on('close', (code) => {
    console.log('Prueba terminada con código:', code);
    if (fs.existsSync(OUTPUT_FILE)) {
        console.log('¡ÉXITO! Archivo generado:', fs.statSync(OUTPUT_FILE).size, 'bytes');
    } else {
        console.log('FALLO: El archivo no se generó.');
    }
    process.exit(code);
});
