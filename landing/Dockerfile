FROM nginx:alpine
COPY index.html privacy.html compare.html claude-desktop-multiple-accounts.html terms.html legal.html key.html copy.html manage.html thanks.html visit.js sitemap.xml robots.txt app-icon.png app-screenshot.png cleanup.png usage.png video-poster.jpg og-image.png appcast.xml SwitchForClaude*.dmg /usr/share/nginx/html/
COPY zh /usr/share/nginx/html/zh
# IndexNow key (Bing, Yandex, Naver, Seznam): proves URL submissions come from this site.
COPY a1866706aae1282ac6b32e9d1f95c453.txt /usr/share/nginx/html/
COPY default.conf.template /etc/nginx/templates/default.conf.template
# Only these two are filled in; nginx's own $variables stay as they are.
ENV NGINX_ENVSUBST_FILTER="^(BUY_URL|KEY_API)$"
EXPOSE 8080
