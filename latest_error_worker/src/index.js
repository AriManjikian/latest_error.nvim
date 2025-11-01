export default {
    async fetch(request, env) {
        const allowedOrigins = [
            'http://localhost:8080',
            'http://localhost:3000',
            'http://localhost:8787',
            'https://www.arimanjikian.com',
            'https://arimanjikian.com',
            'http://www.arimanjikian.com',
            'http://arimanjikian.com',
            'https://arimanjikiancom.vercel.app',
            'http://arimanjikiancom.vercel.app',
        ];

        const origin = request.headers.get('Origin');
        const isAllowed = allowedOrigins.includes(origin);
        const corsHeaders = {
            'Access-Control-Allow-Origin': isAllowed ? origin : '',
            'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type',
        };

        if (request.method === 'OPTIONS') {
            return new Response(null, {
                status: 204,
                headers: corsHeaders,
            });
        }

        if (request.method === 'GET') {
            const latestError = (await env.KV.get('latest_error', { type: 'json' })) || {};

            return new Response(JSON.stringify(latestError), {
                status: 200,
                headers: {
                    ...corsHeaders,
                    'Content-Type': 'application/json',
                },
            });
        }

        if (request.method === 'POST') {
            try {
                const data = await request.json();

                if (!data.filepath || typeof data.line !== 'number' || typeof data.column !== 'number' || !data.message) {
                    return new Response('Invalid data', {
                        status: 400,
                        headers: corsHeaders,
                    });
                }

                const timestamp = new Date().toISOString();

                const latestError = {
                    ...data,
                    timestamp,
                };

                await env.KV.put('latest_error', JSON.stringify(latestError));

                console.log('Neovim error received:', latestError);

                return new Response('Error received', {
                    status: 200,
                    headers: corsHeaders,
                });
            } catch (e) {
                console.error('Error in POST handler:', e);
                return new Response('Bad request', {
                    status: 400,
                    headers: corsHeaders,
                });
            }
        }

        return new Response('Method Not Allowed', {
            status: 405,
            headers: corsHeaders,
        });
    },
};
