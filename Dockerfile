FROM ruby:3.4-slim

RUN apt-get update -qq && apt-get install -y build-essential libpq-dev nodejs npm && rm -rf /var/lib/apt/lists/*

WORKDIR /rails
COPY Gemfile Gemfile.lock .ruby-version ./
RUN bundle install

COPY . .
RUN SECRET_KEY_BASE_DUMMY=1 bundle exec rails assets:precompile

EXPOSE 3000
CMD ["bin/rails", "server", "-b", "0.0.0.0"]
