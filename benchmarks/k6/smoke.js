import { getHello } from './lib/hello.js';

export const options = {
    vus: 1,
    iterations: 100,
    thresholds: {
        checks: ['rate==1'],
        http_req_failed: ['rate==0'],
    },
};

export default function () {
    getHello(__ENV.BASE_URL);
}
