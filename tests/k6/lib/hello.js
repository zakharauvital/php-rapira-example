import http from 'k6/http';
import { check } from 'k6';

export function getHello(baseUrl) {
    const res = http.get(`${baseUrl}/hello`, { tags: { name: 'GET /hello' } });

    check(res, {
        'status is 200': (r) => r.status === 200,
        'content-type is text/plain': (r) => r.headers['Content-Type'] === 'text/plain',
        'body has greeting': (r) => r.body.includes('Hello from Rapira dispatcher on PHP 8.5'),
        'body echoes request': (r) => r.body.includes('GET /hello'),
    });
}
