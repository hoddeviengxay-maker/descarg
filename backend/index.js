const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const { execFile, spawn } = require('child_process');
const path = require('path');
const { pipeline } = require('stream');
const bonjour = require('bonjour')();
const ffmpeg = require('@ffmpeg-installer/ffmpeg');

const FFMPEG_PATH = ffmpeg.path;
console.log(`[FFmpeg] Detectado en: ${FFMPEG_PATH}`);
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;
const YTDLP_PATH = path.join(__dirname, 'yt-dlp.exe');

app.use(cors());
app.use(morgan('dev'));
app.use(express.json());

// --- Configuración de Auto-Descubrimiento (mDNS) ---
const service = bonjour.publish({ 
    name: 'AntigravityDownloader', 
    type: 'antigravity', 
    protocol: 'tcp',
    port: PORT 
});

service.on('up', () => {
    console.log(`[mDNS] Servicio anunciado en la red local`);
});

// Endpoint para analizar la URL usando yt-dlp
app.post('/analyze', async (req, res) => {
    const { url } = req.body;
    
    if (!url) {
        return res.status(400).json({ error: 'URL is required' });
    }

    try {
        console.log(`Analizando con yt-dlp: ${url}`);
        
        // Usamos cabeceras de navegador para evitar bloqueos en FB/IG
        const args = [
            '--dump-json',
            '--no-playlist',
            '--user-agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            url
        ];

        execFile(YTDLP_PATH, args, (error, stdout, stderr) => {
            if (error) {
                console.error('Error yt-dlp:', stderr);
                return res.status(500).json({ error: `No se pudo analizar este video. Verifica que el link sea público.` });
            }

            try {
                const info = JSON.parse(stdout);
                
                // Filtro más flexible para soportar Facebook e Instagram
                // Buscamos formatos que tengan audio y video, sin importar la extensión
                const formats = info.formats
                    .filter(f => (f.vcodec !== 'none' && f.acodec !== 'none') || f.ext === 'mp4')
                    .map(f => ({
                        quality: f.resolution || f.format_note || f.height + 'p' || 'Standard',
                        extension: f.ext || 'mp4',
                        size: f.filesize || f.filesize_approx || null,
                        url: f.url,
                        itag: f.format_id
                    }));

                // Si no hay formatos combinados, intentamos tomar los que tengan video
                const finalFormats = formats.length > 0 ? formats : info.formats
                    .filter(f => f.vcodec !== 'none')
                    .slice(0, 3)
                    .map(f => ({
                        quality: f.resolution || f.format_note || 'Video Only',
                        extension: f.ext || 'mp4',
                        size: f.filesize || f.filesize_approx || null,
                        url: f.url,
                        itag: f.format_id
                    }));

                // Agregar opción sintética de "Mejor Audio MP3"
                finalFormats.push({
                    quality: 'Mejor Audio (MP3)',
                    extension: 'mp3',
                    size: null,
                    url: info.webpage_url, // Usamos la URL original para extracción directa
                    itag: 'bestaudio'
                });

                const metadata = {
                    title: info.title || 'Video de Redes Sociales',
                    thumbnail: info.thumbnail || 'https://via.placeholder.com/150',
                    duration: (info.duration || 0),
                    author: info.uploader || info.channel || 'Autor desconocido',
                    formats: finalFormats
                };

                res.json(metadata);
            } catch (parseError) {
                console.error('Error parseando JSON:', parseError);
                res.status(500).json({ error: 'Error al procesar la información del video' });
            }
        });
    } catch (error) {
        console.error('Error general:', error.message);
        res.status(500).json({ error: `Error interno: ${error.message}` });
    }
});

// Endpoint para descarga (proxy del stream con yt-dlp)
app.get('/download', (req, res) => {
    const { videoUrl, itag, title } = req.query;

    if (!videoUrl || !itag) {
        return res.status(400).json({ error: 'videoUrl and itag are required' });
    }

    try {
        const isAudio = itag === 'bestaudio';
        const fileName = title ? `${title}.${isAudio ? 'mp3' : 'mp4'}` : `download.${isAudio ? 'mp3' : 'mp4'}`;
        
        res.header('Content-Disposition', `attachment; filename="${encodeURIComponent(fileName)}"`);
        
        if (isAudio) {
            console.log(`[Audio] Fase 1: Resolviendo URL para ${videoUrl}`);
            
            const urlResolver = spawn(YTDLP_PATH, [
                '-f', 'bestaudio',
                '--get-url',
                '--no-playlist',
                '--user-agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                videoUrl
            ]);

            let streamUrl = '';
            urlResolver.stdout.on('data', (d) => streamUrl += d.toString());
            
            urlResolver.on('close', (code) => {
                streamUrl = streamUrl.trim();
                if (code !== 0 || !streamUrl) {
                    console.error(`[Audio Error] Falló resolución (Código ${code})`);
                    if (!res.headersSent) res.status(500).send('Error al obtener audio');
                    return;
                }

                console.log(`[Audio] Fase 2: Iniciando conversión desde flujo: ${streamUrl.substring(0, 50)}...`);

                const converter = spawn(FFMPEG_PATH, [
                    '-i', streamUrl,
                    '-f', 'mp3',
                    '-acodec', 'libmp3lame',
                    'pipe:1'
                ]);

                pipeline(converter.stdout, res, (err) => {
                    if (err) console.error('[Audio] Error de transmisión final:', err);
                });

                converter.stderr.on('data', (d) => {
                    const msg = d.toString();
                    if (msg.includes('size=')) {
                        // Log de progreso de ffmpeg (opcional silenciar para limpiar terminal)
                        // console.log(`[ffmpeg conversion]: ${msg.substring(0, 50)}`);
                    } else if (msg.includes('Error')) {
                        console.error(`[ffmpeg error]: ${msg}`);
                    }
                });

                req.on('close', () => {
                    converter.kill();
                    console.log('[Audio] Descarga cancelada por el usuario.');
                });
            });

            urlResolver.stderr.on('data', (d) => console.log(`[yt-dlp url-resolve]: ${d.toString()}`));
        } else {
            console.log(`[Video] Iniciando descarga: ${videoUrl} itag: ${itag}`);
            const downloader = spawn(YTDLP_PATH, [
                '-f', itag,
                '--user-agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                '-o', '-',
                videoUrl
            ]);

            pipeline(downloader.stdout, res, (err) => {
                if (err) {
                    console.error('[Video Pipeline Error]:', err);
                    if (!res.headersSent) res.status(500).json({ error: 'Error en descarga de video' });
                }
            });

            downloader.stderr.on('data', (data) => {
                console.error(`[ytdlp video log]: ${data.toString().split('\n')[0]}`);
            });

            req.on('close', () => {
                downloader.kill();
                console.log('[Video] Conexión cerrada por el cliente.');
            });
        }

    } catch (error) {
        console.error('Error in download:', error.message);
        res.status(500).json({ error: `Fallo en la descarga: ${error.message}` });
    }
});

app.listen(PORT, '0.0.0.0', () => {
    console.log(`Backend Multired de Antigravity corriendo en puerto ${PORT}`);
});
