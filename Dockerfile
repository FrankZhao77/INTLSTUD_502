FROM ruby:3.3-bookworm

RUN apt-get update -qq && \
    apt-get install -y \
    build-essential \
    libpq-dev \
    libvips \
    postgresql-client && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /rails

COPY Gemfile Gemfile.lock .ruby-version ./

RUN bundle install

COPY . .

EXPOSE 3000

CMD ["bash", "-lc", "rm -f tmp/pids/server.pid && bin/rails server -b 0.0.0.0"]