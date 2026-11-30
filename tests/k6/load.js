import { getHello } from './lib/hello.js';

export const options = {
    scenarios: {
        constant_rps: {
            executor: 'constant-arrival-rate',
            rate: 1000,
            timeUnit: '1s',
            duration: '30s',
            preAllocatedVUs: 50,
            maxVUs: 200,
        },
    },
    thresholds: {
        checks: ['rate>0.99'],
        http_req_failed: ['rate<0.01'],
        http_req_duration: ['p(95)<50', 'p(99)<100'],
        dropped_iterations: ['count==0'],
    },
};

export default function () {
    getHello(__ENV.BASE_URL);
}
