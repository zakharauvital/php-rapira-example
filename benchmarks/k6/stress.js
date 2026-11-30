import exec from 'k6/execution';
import { Gauge } from 'k6/metrics';
import { getHello } from './lib/hello.js';

const START_RATE = 1000;
const END_RATE = 50000;

const targetRps = new Gauge('target_rps');

export const options = {
    scenarios: {
        ramping_rps: {
            executor: 'ramping-arrival-rate',
            startRate: START_RATE,
            timeUnit: '1s',
            preAllocatedVUs: 100,
            maxVUs: 2000,
            stages: [{ target: END_RATE, duration: '2m' }],
        },
    },
    thresholds: {
        http_req_failed: [{ threshold: 'rate<0.01', abortOnFail: true }],
        http_req_duration: [{ threshold: 'p(95)<50', abortOnFail: true, delayAbortEval: '10s' }],
        dropped_iterations: [{ threshold: 'count<10000', abortOnFail: true }],
    },
};

export default function () {
    targetRps.add(START_RATE + (END_RATE - START_RATE) * exec.scenario.progress);
    getHello(__ENV.BASE_URL);
}
