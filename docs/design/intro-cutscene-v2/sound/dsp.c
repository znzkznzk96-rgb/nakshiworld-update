// 소리 계산에서 느린 부분만 C로. kit.py가 부른다. 만들기: gcc -O3 -march=native -ffast-math -shared -fPIC -o dsp.so dsp.c -lm
#include <math.h>
#include <stdint.h>
// 때마다 높이가 바뀌는 거름틀(상태 변수형). mode 0=낮은 쪽, 1=가운데, 2=높은 쪽
void svf(const double *x, double *y, int64_t n, const double *fc, const double *q, int mode, double sr) {
  double a = 0, b = 0;
  for (int64_t i = 0; i < n; i++) {
    double g = tan(M_PI * fmin(fc[i], sr * .47) / sr), k = 1. / q[i], h = 1. / (1. + g * (g + k));
    double v3 = x[i] - b, v1 = h * (a + g * v3), v2 = b + g * v1; a = 2 * v1 - a; b = 2 * v2 - b;
    y[i] = mode == 0 ? v2 : mode == 1 ? k * v1 : x[i] - k * v1 - v2;
  }
}
// 잦아드는 울림 여러 개를 한꺼번에: 물방울·유리·타일 조각. 하나마다 [시작(표본), 높이, 잦아듦(1/초), 세기, 높이 변화(1/초), 왼쪽, 오른쪽, 처음 부푸는 시간]
void pings(double *out, int64_t n, const double *e, int64_t m, double sr) {
  for (int64_t j = 0; j < m; j++) {
    const double *p = e + j * 8; int64_t s = (int64_t)p[0]; double ph = 0, d = exp(-p[2] / sr), a = p[3], at = fmax(p[7] * sr, 1.);
    int64_t len = (int64_t)(fmin(9. / p[2], 8.) * sr); double am = a;
    for (int64_t i = 0; i < len; i++) {
      int64_t k = s + i; if (k >= n) break;
      double f = p[1] * (1. + p[4] * i / sr); if (f > sr * .46 || f < 10) break;
      ph += 2 * M_PI * f / sr; double w = i < at ? .5 - .5 * cos(M_PI * i / at) : 1.;
      if (k >= 0) { double v = am * w * sin(ph); out[2 * k] += v * p[5]; out[2 * k + 1] += v * p[6]; }
      am *= d;
    }
  }
}
// 앞을 내다보는 누름틀: thr를 넘으려는 순간 전부터 부드럽게 줄여 절대 넘지 않게 한다. x는 좌우 번갈아, g에 줄인 정도를 남긴다
void limiter(const double *x, int64_t n, double thr, double rel, double sr, double *g, int64_t la, int64_t *q) {
  double cr = exp(-1. / (rel * sr)), e = 1., sum = 0; int64_t h = 0, t = 0;
#define NEED(i) (fmax(fabs(x[2 * (i)]), fabs(x[2 * (i) + 1])) > thr ? thr / fmax(fabs(x[2 * (i)]), fabs(x[2 * (i) + 1])) : 1.)
  for (int64_t i = 0; i < n + la; i++) {      // 앞으로 la 안에서 가장 많이 줄여야 하는 값
    if (i < n) { double v = NEED(i); while (t > h && NEED(q[t - 1]) >= v) t--; q[t++] = i; }
    int64_t k = i - la; if (k < 0) continue;
    while (h < t && q[h] < k) h++;
    double m = h < t ? NEED(q[h]) : 1.; e = m < e ? m : m + (e - m) * cr; g[k] = e;
  }
  static double b[1 << 14]; for (int64_t i = 0; i < la; i++) { b[i] = g[0]; sum += g[0]; }      // la 길이로 고르게 펴서 꺾이지 않게
  for (int64_t i = 0; i < n; i++) { int64_t j = i % la; sum += g[i] - b[j]; b[j] = g[i]; g[i] = sum / la; }
}
