// Endereço da API usado pelo frontend.
// Local (Docker): o Nginx encaminha /api/ para a API, então basta '/api/v1'.
// Na nuvem (Cloudflare): troque a URL abaixo pelo endereço da API hospedada.
window.SIGLOG_API =
  location.hostname.endsWith('.workers.dev') || location.hostname.endsWith('.pages.dev')
    ? 'https://COLOQUE-AQUI-O-ENDERECO-DA-API.onrender.com/api/v1'
    : '/api/v1';
