FROM docker.io/library/ruby:3.2-bookworm

ENV OPENVOX_GEM_VERSION="~> 9.0"

WORKDIR /workspace

COPY Gemfile Gemfile.lock .

RUN apt-get update \
&& apt-get install -y --no-install-recommends git \
&& rm -rf /var/lib/apt/lists/* \
&& bundle install

CMD ["bash"]
