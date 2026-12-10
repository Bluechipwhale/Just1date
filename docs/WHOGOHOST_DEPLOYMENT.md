# WhoGoHost deployment

## Supported setup

Use a WhoGoHost Linux VPS (Docker + SSH/root access). The current application is not a PHP/shared-hosting application: it runs Next.js, an Express API, PostgreSQL migrations, Redis-backed rate limiting, object storage, and an optional LiveKit media provider. A shared/cPanel plan can host the static export only; it cannot run the complete production stack.

## Required services on the VPS

- Reverse proxy with TLS (Caddy or Nginx)
- Next.js web process
- Express API process
- PostgreSQL 15+
- Redis 7+
- S3-compatible object storage (WhoGoHost object storage or a separate bucket)
- LiveKit or another WebRTC provider for audio/video calls
- SMTP provider for confirmation and recovery email

## Environment

Create production environment variables from `.env.example` and never commit secrets:

```text
NODE_ENV=production
WEB_ORIGIN=https://your-domain.example
API_URL=https://api.your-domain.example
DATABASE_URL=postgresql://just1date:***@127.0.0.1:5432/just1date
REDIS_URL=redis://127.0.0.1:6379
SUPABASE_URL=https://auth.your-domain.example
SUPABASE_ANON_KEY=replace-me
SUPABASE_SERVICE_ROLE_KEY=replace-me
LIVEKIT_URL=wss://your-livekit.example
LIVEKIT_API_KEY=replace-me
LIVEKIT_API_SECRET=replace-me
```

## Deployment sequence

1. Provision the VPS and attach the domain DNS records.
2. Install Docker, Node 24, and a firewall; allow only 80/443 and SSH.
3. Start PostgreSQL and Redis with persistent volumes.
4. Apply `supabase/migrations/*.sql` using the database migration command.
5. Configure auth, storage, SMTP, and LiveKit endpoints.
6. Build `@just1date/web` and `@just1date/api` with production environment variables.
7. Put the reverse proxy in front of web and API, enable HTTPS, and run health probes.
8. Configure daily database backups and an off-server backup copy before launch.

## Important limitation

WhoGoHost account access, VPS provisioning, DNS, SMTP, and media-provider credentials are external account actions. They cannot be completed from this workstation without the VPS plan, server IP/SSH access, and the domain you want to use.
