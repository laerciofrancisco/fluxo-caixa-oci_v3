// Pico do requisito: 50 req/s, com no máximo 5% de perda.
import http from 'k6/http';

export const options = {
  scenarios: {
    pico: {
      executor: 'constant-arrival-rate',
      rate: 50,
      timeUnit: '1s',
      duration: '10m',
      preAllocatedVUs: 50,
      maxVUs: 200,
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.025'],
    http_req_duration: ['p(95)<200'],
    dropped_iterations: ['count<750'], // 2,5% + 2,5% de falhas = até 5% de perda
  },
};

export default function () {
  http.get(`${__ENV.BASE_URL}/consolidado/2027-01-01`, {
    headers: { Authorization: `Bearer ${__ENV.TOKEN}` },
    timeout: '2s',
  });
}
